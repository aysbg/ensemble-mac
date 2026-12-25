import AppKit
import CoreGraphics
import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    // MARK: Observed state

    private(set) var mood: Mood
    private(set) var volume: Double
    private(set) var isPlaying: Bool
    private(set) var isHeld: Bool = false
    /// True while the app is in its own full-screen Space. The window server
    /// no longer lists other apps there, so the last live ensemble is kept
    /// frozen and audible until the user leaves full screen.
    private(set) var isFullScreenFrozen: Bool = false

    /// The voices currently on the field (live, or frozen while held).
    private(set) var voices: [Voice] = []
    private(set) var selectedVoiceID: UInt32?
    private(set) var soloedVoiceID: UInt32?

    private(set) var pieceTitle: String
    private(set) var programNote: String
    private(set) var noteSource: NoteSource = .fieldNote
    private(set) var isGeneratingNote = false

    private(set) var audioError: String?
    private(set) var isAudioRunning = false

    // MARK: Ignored internals

    @ObservationIgnored private let scanner: WindowScanner
    @ObservationIgnored private let audio: SynthEngine
    @ObservationIgnored private let noteService: ProgramNoteService
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var started = false
    @ObservationIgnored private var isRunningTests = false
    @ObservationIgnored private var liveVoices: [Voice] = []
    @ObservationIgnored private var heldVoices: [Voice] = []
    @ObservationIgnored private var noteTask: Task<Void, Never>?
    @ObservationIgnored private var noteKey: String?
    @ObservationIgnored private var activityToken: NSObjectProtocol?

    /// Registered by MainView from SwiftUI's openWindow environment so the
    /// AppKit status item can reopen the main scene if it was fully closed.
    @ObservationIgnored var openMainWindowAction: (() -> Void)?

    // MARK: Preferences

    private enum Keys {
        static let mood = "ensemble.mood"
        static let volume = "ensemble.volume"
        static let isPlaying = "ensemble.isPlaying"
    }

    // MARK: Init

    init() {
        let defaults = UserDefaults.standard
        // QA launches can start from clean preferences without touching the
        // app's saved state file by hand.
        if ProcessInfo.processInfo.arguments.contains("--reset-prefs") {
            defaults.removeObject(forKey: Keys.mood)
            defaults.removeObject(forKey: Keys.volume)
            defaults.removeObject(forKey: Keys.isPlaying)
        }
        let initialMood = Mood(rawValue: defaults.string(forKey: Keys.mood) ?? "") ?? .sunroom
        let initialVolume: Double
        if defaults.object(forKey: Keys.volume) != nil {
            initialVolume = min(max(defaults.double(forKey: Keys.volume), 0), 1)
        } else {
            initialVolume = 0.62
        }
        let initialPlaying: Bool
        if defaults.object(forKey: Keys.isPlaying) != nil {
            initialPlaying = defaults.bool(forKey: Keys.isPlaying)
        } else {
            initialPlaying = true
        }

        mood = initialMood
        volume = initialVolume
        isPlaying = initialPlaying

        let fallback = ProgramNoteService.fallback(mood: initialMood, appNames: [], voiceCount: 0)
        pieceTitle = fallback.title
        programNote = fallback.note

        scanner = WindowScanner()
        audio = SynthEngine()
        noteService = ProgramNoteService()
        isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil

        audio.onError = { [weak self] message in
            DispatchQueue.main.async {
                self?.handleAudioError(message)
            }
        }
    }

    // MARK: Lifecycle

    func start() {
        guard !started else { return }
        started = true
        if isRunningTests { return }

        audio.update(targets: [])
        if isPlaying {
            if !attemptStartAudio() {
                isPlaying = false
            }
        }
        applyAudioVolume()
        updateActivity()

        refreshWindows(forceNote: true)

        let timer = Timer(timeInterval: 0.12, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshWindows()
            }
        }
        timer.tolerance = 0.025
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func shutdown() {
        timer?.invalidate()
        timer = nil
        noteTask?.cancel()
        noteTask = nil
        endActivity()
        audio.stop()
        isAudioRunning = false
    }

    // MARK: Window scan

    private func refreshWindows(forceNote: Bool = false) {
        guard !isRunningTests else { return }

        let geometry = DesktopGeometry.current()
        let windows = scanner.scan(geometry: geometry)
        let mapped = VoiceMapper.map(
            windows: windows,
            geometry: geometry,
            mood: mood,
            previous: liveVoices
        )
        if windows.isEmpty, Self.isMainWindowFullScreen() {
            liveVoices = voices
            if !isFullScreenFrozen {
                isFullScreenFrozen = true
            }
            return
        }
        if isFullScreenFrozen {
            isFullScreenFrozen = false
        }
        liveVoices = mapped

        guard !isHeld else { return }

        guard mapped != voices else { return }
        voices = mapped
        reconcileSelection()
        pushTargets()
        scheduleNoteIfNeeded(force: forceNote)
    }

    private static func isMainWindowFullScreen() -> Bool {
        NSApp.windows.contains { window in
            window.title == "Ensemble" && !(window is NSPanel) && window.styleMask.contains(.fullScreen)
        }
    }

    private func reconcileSelection() {
        let ids = Set(voices.map(\.id))
        if let selectedVoiceID, !ids.contains(selectedVoiceID) {
            self.selectedVoiceID = nil
        }
        if let soloedVoiceID, !ids.contains(soloedVoiceID) {
            self.soloedVoiceID = nil
            pushTargets()
        }
    }

    private func pushTargets() {
        let targets = VoiceTarget.targets(for: voices, soloedID: soloedVoiceID)
        audio.update(targets: targets)
    }

    // MARK: Transport

    func togglePlayback() {
        setPlaying(!isPlaying)
    }

    func setPlaying(_ playing: Bool) {
        if playing {
            guard attemptStartAudio() else {
                isPlaying = false
                applyAudioVolume()
                updateActivity()
                persistPlayback()
                return
            }
            isPlaying = true
        } else {
            isPlaying = false
            audio.stop()
            isAudioRunning = false
        }
        applyAudioVolume()
        updateActivity()
        persistPlayback()
    }

    func retryAudio() {
        audioError = nil
        if attemptStartAudio() {
            isPlaying = true
            applyAudioVolume()
            updateActivity()
            persistPlayback()
        } else {
            isPlaying = false
            applyAudioVolume()
            updateActivity()
            persistPlayback()
        }
    }

    func setVolume(_ value: Double) {
        volume = min(max(value, 0), 1)
        UserDefaults.standard.set(volume, forKey: Keys.volume)
        applyAudioVolume()
    }

    private func attemptStartAudio() -> Bool {
        do {
            try audio.start()
            isAudioRunning = true
            audioError = nil
            return true
        } catch {
            isAudioRunning = false
            audioError = "Audio couldn't start. Check your output device, then try again."
            NSLog("Ensemble audio start failed: %@", String(describing: error))
            return false
        }
    }

    private func applyAudioVolume() {
        if isPlaying, isAudioRunning {
            audio.setOutputVolume(Float(volume * 0.9))
        } else {
            audio.setOutputVolume(0)
        }
    }

    private func handleAudioError(_ message: String) {
        isAudioRunning = false
        audioError = "Audio stopped. \(message)"
        isPlaying = false
        audio.stop()
        applyAudioVolume()
        updateActivity()
        persistPlayback()
    }

    private func persistPlayback() {
        UserDefaults.standard.set(isPlaying, forKey: Keys.isPlaying)
    }

    private func updateActivity() {
        if isPlaying {
            if activityToken == nil {
                activityToken = ProcessInfo.processInfo.beginActivity(
                    options: [.userInitiatedAllowingIdleSystemSleep],
                    reason: "Ensemble is playing a live score."
                )
            }
        } else {
            endActivity()
        }
    }

    private func endActivity() {
        if let activityToken {
            ProcessInfo.processInfo.endActivity(activityToken)
            self.activityToken = nil
        }
    }

    // MARK: Mood & hold

    func setMood(_ newMood: Mood) {
        guard newMood != mood else { return }
        mood = newMood
        UserDefaults.standard.set(mood.rawValue, forKey: Keys.mood)

        if isHeld {
            heldVoices = heldVoices.map { revoice($0, mood: newMood) }
            voices = heldVoices
        } else {
            liveVoices = liveVoices.map { revoice($0, mood: newMood) }
            if liveVoices != voices {
                voices = liveVoices
                reconcileSelection()
            }
        }
        pushTargets()
        scheduleNoteIfNeeded(force: true)
    }

    private func revoice(_ voice: Voice, mood: Mood) -> Voice {
        var updated = voice
        updated.midi = mood.midi(forNormalizedPitch: 1.0 - Double(voice.unitPoint.y))
        updated.instrument = VoiceCharacter.instrument(
            forApp: voice.appName,
            bundleIdentifier: voice.bundleIdentifier,
            mood: mood
        )
        return updated
    }

    func toggleHold() {
        setHeld(!isHeld)
    }

    func setHeld(_ held: Bool) {
        if held {
            guard !voices.isEmpty else { return }
            heldVoices = voices
            isHeld = true
            pushTargets()
        } else {
            guard isHeld else { return }
            isHeld = false
            heldVoices = []
            voices = liveVoices
            reconcileSelection()
            pushTargets()
            scheduleNoteIfNeeded(force: true)
        }
    }

    var canHold: Bool { !voices.isEmpty || isHeld }

    // MARK: Selection & solo

    var selectedVoice: Voice? {
        guard let selectedVoiceID else { return nil }
        return voices.first { $0.id == selectedVoiceID }
    }

    var isSelectedVoiceSoloed: Bool {
        guard let selectedVoiceID else { return false }
        return soloedVoiceID == selectedVoiceID
    }

    func selectVoice(_ id: UInt32?) {
        guard let id else {
            clearSelection()
            return
        }
        guard voices.contains(where: { $0.id == id }) else { return }
        selectedVoiceID = id
        if let soloedVoiceID, soloedVoiceID != id {
            self.soloedVoiceID = nil
            pushTargets()
        }
    }

    func toggleSolo() {
        guard let selectedVoiceID else { return }
        if soloedVoiceID == selectedVoiceID {
            soloedVoiceID = nil
        } else {
            soloedVoiceID = selectedVoiceID
        }
        pushTargets()
    }

    func clearSelection() {
        let hadSolo = soloedVoiceID != nil
        selectedVoiceID = nil
        soloedVoiceID = nil
        if hadSolo { pushTargets() }
    }

    // MARK: Derived display values

    var voiceCount: Int { voices.count }

    var uniqueAppNames: [String] {
        var seen = Set<String>()
        var out: [String] = []
        for voice in voices {
            let key = voice.appName.lowercased()
            if seen.insert(key).inserted { out.append(voice.appName) }
        }
        return out
    }

    var clockText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "H:mm"
        return formatter.string(from: Date())
    }

    // MARK: On-device program note

    private func scheduleNoteIfNeeded(force: Bool = false) {
        let apps = uniqueAppNames.sorted()
        let count = voices.count
        let key = "\(mood.rawValue)|\(count)|\(apps.joined(separator: "|"))"

        if !force, key == noteKey { return }
        noteKey = key
        noteTask?.cancel()
        noteTask = nil

        let fallback = ProgramNoteService.fallback(mood: mood, appNames: apps, voiceCount: count)
        pieceTitle = fallback.title
        programNote = fallback.note
        noteSource = .fieldNote

        guard count > 0, ProgramNoteService.isFoundationModelAvailable() else {
            isGeneratingNote = false
            return
        }

        let mood = self.mood
        let service = noteService
        isGeneratingNote = true

        noteTask = Task { @MainActor [weak self] in
            let generated = await service.generate(mood: mood, appNames: apps, voiceCount: count)
            guard !Task.isCancelled, let self else { return }
            guard self.noteKey == key else { return }
            self.pieceTitle = generated.title
            self.programNote = generated.note
            self.noteSource = generated.source
            self.isGeneratingNote = false
        }
    }

    /// Used by the in-app debug/automation harness to force a note refresh.
    func regenerateNote() {
        scheduleNoteIfNeeded(force: true)
    }

    // MARK: First-launch help

    /// Writes a tiny starter note in our own temporary directory and opens it
    /// with TextEdit. TextEdit is a normal external window, so Ensemble
    /// immediately gets a real second window to sing. No permissions involved.
    func openStarterWindow() {
        let directory = FileManager.default.temporaryDirectory
        let url = directory.appendingPathComponent("Ensemble Starter.txt")
        if !FileManager.default.fileExists(atPath: url.path) {
            let text = """
            Ensemble — a starter window

            Every open window becomes a voice.
            Move this window up and down to change its pitch.
            Move it left and right to place it in space.
            Resize it to change its body.

            Close this window and the voice fades out.
            Nothing here leaves your Mac.
            """
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
        NSWorkspace.shared.open(url)
    }

    /// Called when the app becomes active so the first frame after switching
    /// back is current instead of waiting for the next timer tick.
    func refreshNow() {
        refreshWindows()
    }

    // MARK: Test and snapshot support

    /// Forces the audio-error presentation for visual QA. Never called by
    /// normal app behavior.
    func debugInjectAudioError(_ message: String) {
        audio.stop()
        isAudioRunning = false
        isPlaying = false
        audioError = message
        applyAudioVolume()
        updateActivity()
        persistPlayback()
    }
}
