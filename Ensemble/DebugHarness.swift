import AppKit
import Foundation
import SwiftUI

/// Unattended visual QA harness. Activated only by explicit launch arguments.
/// It drives the real AppModel and captures the real window using AppKit's
/// own display caching, so no Screen Recording permission is needed.
@MainActor
final class DebugHarness {
    static let shared = DebugHarness()
    private var didStart = false

    /// Snapshot launches must be deterministic: the user's keyboard (or an
    /// automation host) must not be able to pause or hold the app mid-capture.
    static var isSnapshotRun: Bool {
        let args = ProcessInfo.processInfo.arguments
        return args.contains("--snapshot") || args.contains("--sequence")
    }

    private static func log(_ line: String) {
        print(line)
        fflush(stdout)
        guard let path = ProcessInfo.processInfo.environment["ENSEMBLE_QA_REPORT"] else { return }
        let url = URL(fileURLWithPath: path)
        let data = (line + "\n").data(using: .utf8) ?? Data()
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            try? data.write(to: url, options: .atomic)
        }
    }

    func startIfRequested(model: AppModel) {
        guard !didStart else { return }
        didStart = true

        let args = ProcessInfo.processInfo.arguments
        if let sequenceIndex = args.firstIndex(of: "--sequence"), sequenceIndex + 1 < args.count {
            startSequence(directory: args[sequenceIndex + 1], args: args, model: model)
            return
        }
        guard let snapshotIndex = args.firstIndex(of: "--snapshot"), snapshotIndex + 1 < args.count else {
            return
        }
        let outputPath = args[snapshotIndex + 1]
        let scenario = value(after: "--scenario", in: args) ?? "default"
        let delay = Double(value(after: "--snapshot-delay", in: args) ?? "")
        let windowSize = Self.parseSize(value(after: "--window-size", in: args))

        NSApp.activate(ignoringOtherApps: true)

        // Give SwiftUI one frame to lay out and the first window scan to run.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            if let windowSize {
                Self.setWindowSize(windowSize)
            }
            let fullscreen = ProcessInfo.processInfo.environment["ENSEMBLE_QA_FULLSCREEN"] == "1" || ProcessInfo.processInfo.arguments.contains("--fullscreen")
            let roundtrip = ProcessInfo.processInfo.environment["ENSEMBLE_QA_FULLSCREEN_ROUNDTRIP"] == "1"
            if fullscreen || roundtrip {
                NSApp.windows.first(where: { $0.title == "Ensemble" && !($0 is NSPanel) })?.toggleFullScreen(nil)
            }
            if roundtrip {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.7) {
                    NSApp.windows.first(where: { $0.title == "Ensemble" && !($0 is NSPanel) })?.toggleFullScreen(nil)
                }
            }
            Self.apply(scenario: scenario, model: model)
            let minimum = delay ?? (roundtrip ? 5.8 : (fullscreen ? 3.0 : (scenario == "empty" ? 0.9 : 0.7)))
            let started = Date()
            Self.waitForQuiet(model: model, started: started, minimum: minimum) {
                Self.bringToFront()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                    Self.capture(path: outputPath, model: model, scenario: scenario)
                    fflush(stdout)
                    model.shutdown()
                    exit(0)
                }
            }
        }
    }

    /// QA animation capture: applies the scenario, then writes N real window
    /// frames at a fixed interval relative to launch. Used to inspect motion,
    /// trails, and fade behavior without Screen Recording permission.
    private func startSequence(directory: String, args: [String], model: AppModel) {
        let scenario = value(after: "--scenario", in: args) ?? "default"
        let start = Double(value(after: "--sequence-start", in: args) ?? "") ?? 1.4
        let interval = max(0.06, Double(value(after: "--sequence-interval", in: args) ?? "") ?? 0.14)
        let frameCount = max(1, min(24, Int(value(after: "--sequence-frames", in: args) ?? "") ?? 6))
        let dirURL = URL(fileURLWithPath: directory, isDirectory: true)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        let launchDate = Date()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            Self.apply(scenario: scenario, model: model)
        }
        for index in 0..<frameCount {
            let target = launchDate.addingTimeInterval(start + Double(index) * interval)
            let delay = max(0.05, target.timeIntervalSinceNow)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                Self.bringToFront()
                let name = String(format: "frame-%02d.png", index)
                Self.capture(path: dirURL.appendingPathComponent(name).path, model: model, scenario: scenario)
                if index == frameCount - 1 {
                    fflush(stdout)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        model.shutdown()
                        exit(0)
                    }
                }
            }
        }
    }

    private func value(after flag: String, in args: [String]) -> String? {
        guard let index = args.firstIndex(of: flag), index + 1 < args.count else { return nil }
        return args[index + 1]
    }

    private static func parseSize(_ raw: String?) -> CGSize? {
        guard let raw else { return nil }
        let parts = raw.lowercased().split(separator: "x").compactMap { Double($0) }
        guard parts.count == 2, parts[0] >= 900, parts[1] >= 620 else { return nil }
        return CGSize(width: parts[0], height: parts[1])
    }

    private static func setWindowSize(_ size: CGSize) {
        guard let screen = NSScreen.main?.visibleFrame else { return }
        let width = min(size.width, screen.width)
        let height = min(size.height, screen.height)
        let frame = NSRect(
            x: screen.midX - width / 2,
            y: screen.midY - height / 2,
            width: width,
            height: height
        )
        guard let window = NSApp.windows.first(where: { $0.title == "Ensemble" }) else { return }
        window.setFrame(frame, display: true, animate: false)
    }

    private static func waitForQuiet(
        model: AppModel,
        started: Date,
        minimum: TimeInterval,
        completion: @escaping () -> Void
    ) {
        let elapsed = Date().timeIntervalSince(started)
        let maximum: TimeInterval = 11.0
        let noteSettled = !model.isGeneratingNote
        let voicesSettled = model.voices.isEmpty || !model.voices.contains { $0.trail.isEmpty }

        if elapsed >= minimum, noteSettled, voicesSettled {
            completion()
            return
        }
        if elapsed >= maximum {
            completion()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            waitForQuiet(model: model, started: started, minimum: minimum, completion: completion)
        }
    }

    private static func apply(scenario: String, model: AppModel) {
        switch scenario {
        case "select":
            if let id = model.voices.first?.id { model.selectVoice(id) }
        case "select-last":
            if let id = model.voices.last?.id { model.selectVoice(id) }
        case "solo":
            if let id = model.voices.first?.id {
                model.selectVoice(id)
                model.toggleSolo()
            }
        case "hold":
            model.setHeld(true)
        case "mood-dusk":
            model.setMood(.dusk)
        case "mood-deep":
            model.setMood(.deep)
        case "mood-playful":
            model.setMood(.playful)
        case "pause":
            model.setPlaying(false)
        case "pause-hold":
            model.setHeld(true)
            model.setPlaying(false)
        case "error":
            model.debugInjectAudioError("Audio couldn't start. Check your output device, then try again.")
        case "select-pause":
            model.setPlaying(false)
            if let id = model.voices.first?.id { model.selectVoice(id) }
        default:
            break
        }
        Self.log("ENSEMBLE_HARNESS scenario=\(scenario) voices=\(model.voices.count) mood=\(model.mood.rawValue) playing=\(model.isPlaying) audioError=\(model.audioError ?? "nil") held=\(model.isHeld) solo=\(model.soloedVoiceID.map { String($0) } ?? "none") noteSource=\(model.noteSource.rawValue) title=\(model.pieceTitle)")
    }

    private static func bringToFront() {
        NSApp.unhide(nil)
        NSApp.activate()
        _ = NSRunningApplication.current.activate(options: [.activateAllWindows])
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApp.windows.first(where: { $0.title == "Ensemble" && !($0 is NSPanel) }) {
            window.isReleasedWhenClosed = false
            window.makeKeyAndOrderFront(nil)
            window.makeMain()
        }
    }

    private static func capture(path: String, model: AppModel, scenario: String) {
        guard let window = NSApp.windows.first(where: { $0.isVisible && $0.title == "Ensemble" && $0.contentView != nil })
            ?? NSApp.windows.first(where: { $0.isVisible && $0.contentView != nil }) else {
            fputs("ENSEMBLE_HARNESS no window found\n", stderr)
            return
        }
        window.layoutIfNeeded()
        window.displayIfNeeded()

        // The theme frame contains the content plus the traffic lights/rounded
        // window shape. Fall back to the content view if it is unavailable.
        let target: NSView = window.contentView?.superview ?? window.contentView!
        target.layoutSubtreeIfNeeded()
        target.displayIfNeeded()

        let bounds = target.bounds
        guard let rep = target.bitmapImageRepForCachingDisplay(in: bounds) else {
            fputs("ENSEMBLE_HARNESS could not allocate bitmap\n", stderr)
            return
        }
        target.cacheDisplay(in: bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else {
            fputs("ENSEMBLE_HARNESS png encode failed\n", stderr)
            return
        }

        let url = URL(fileURLWithPath: path)
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        do {
            try data.write(to: url, options: .atomic)
            let pixelSize = "\(rep.pixelsWide)x\(rep.pixelsHigh)"
            Self.log("ENSEMBLE_HARNESS wrote \(path) pixels=\(pixelSize) scenario=\(scenario) voices=\(model.voices.count) title=\(model.pieceTitle) noteSource=\(model.noteSource.rawValue)")
            if ProcessInfo.processInfo.environment["ENSEMBLE_QA_VOICES"] == "1" {
                let parts = model.voices.map { voice in
                    "\(voice.appName):\(voice.noteName):trail\(voice.trail.count):x\(String(format: "%.3f", voice.unitPoint.x)):y\(String(format: "%.3f", voice.unitPoint.y))"
                }
                Self.log("ENSEMBLE_HARNESS voices " + parts.joined(separator: " | "))
            }
        } catch {
            fputs("ENSEMBLE_HARNESS write failed: \(error)\n", stderr)
        }
    }
}
