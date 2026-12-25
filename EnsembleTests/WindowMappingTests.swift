import AppKit
import CoreGraphics
import XCTest
@testable import Ensemble

final class WindowMappingTests: XCTestCase {
    private let geometry = DesktopGeometry(unionRect: CGRect(x: 0, y: 0, width: 2000, height: 1000))

    private func window(
        id: UInt32,
        app: String = "Safari",
        bundleID: String? = "com.apple.Safari",
        pid: pid_t = 101,
        frame: CGRect
    ) -> WindowInfo {
        WindowInfo(
            id: id,
            ownerName: app,
            appName: app,
            bundleIdentifier: bundleID,
            pid: pid,
            frame: frame,
            layer: 0
        )
    }

    func testNormalizedPointUsesDesktopUnion() {
        let point = geometry.normalizedPoint(for: CGRect(x: 900, y: 200, width: 200, height: 100))
        XCTAssertEqual(point.x, 0.5, accuracy: 0.0001)
        XCTAssertEqual(point.y, 0.25, accuracy: 0.0001)
    }

    func testNormalizedPointClampsOffscreenWindows() {
        let point = geometry.normalizedPoint(for: CGRect(x: -500, y: -500, width: 100, height: 100))
        XCTAssertEqual(point.x, 0)
        XCTAssertEqual(point.y, 0)
    }

    func testNormalizedArea() {
        let area = geometry.normalizedArea(for: CGRect(x: 0, y: 0, width: 1000, height: 500))
        XCTAssertEqual(area, 0.25, accuracy: 0.0001)
    }

    func testHighRightLargeWindowMapsToHighRightLoudVoice() {
        let frame = CGRect(x: 1500, y: 50, width: 400, height: 200)
        let voices = VoiceMapper.map(
            windows: [window(id: 7, frame: frame)],
            geometry: geometry,
            mood: .sunroom
        )
        let voice = try! XCTUnwrap(voices.first)
        XCTAssertEqual(voice.id, 7)
        XCTAssertEqual(voice.unitPoint.x, 0.85, accuracy: 0.0001)
        XCTAssertEqual(voice.unitPoint.y, 0.15, accuracy: 0.0001)
        XCTAssertGreaterThan(voice.pan, 0.5)
        XCTAssertEqual(voice.pan, 0.7, accuracy: 0.0001)
        XCTAssertGreaterThan(voice.midi, Mood.sunroom.rootMIDI + 24)
        XCTAssertGreaterThan(voice.gain, 0.035)
        XCTAssertLessThanOrEqual(voice.gain, 0.15)
        XCTAssertTrue(voice.trail.count == 1)
        XCTAssertEqual(voice.trail.first?.x ?? -1, 0.85, accuracy: 0.0001)
    }

    func testLargeWindowGetsMoreBodyThanSmallWindow() {
        let small = window(id: 1, frame: CGRect(x: 100, y: 100, width: 140, height: 110))
        let large = window(id: 2, frame: CGRect(x: 100, y: 100, width: 1800, height: 900))
        let voices = VoiceMapper.map(windows: [small, large], geometry: geometry, mood: .sunroom)
        let smallVoice = try! XCTUnwrap(voices.first { $0.id == 1 })
        let largeVoice = try! XCTUnwrap(voices.first { $0.id == 2 })
        XCTAssertGreaterThan(largeVoice.gain, smallVoice.gain)
        XCTAssertEqual(largeVoice.gain, 0.035 + 0.115 * sqrt(0.81), accuracy: 0.0001)
        XCTAssertLessThanOrEqual(largeVoice.gain, 0.15)
    }

    func testMapperQuantizesToMoodScale() {
        for mood in Mood.allCases {
            let allowed = Set(mood.intervals.map { (mood.rootMIDI + $0) % 12 })
            for y in stride(from: 0.0, through: 1.0, by: 0.07) {
                let frame = CGRect(x: 900, y: y * 1000 - 50, width: 200, height: 100)
                let voices = VoiceMapper.map(windows: [window(id: 3, frame: frame)], geometry: geometry, mood: mood)
                let voice = voices[0]
                XCTAssertTrue(allowed.contains(voice.midi % 12))
            }
        }
    }

    func testTrailsAppendOnlyWhenMovedAndAreCapped() {
        var voices: [Voice] = []
        let start = CGRect(x: 100, y: 100, width: 300, height: 200)
        voices = VoiceMapper.map(windows: [window(id: 1, frame: start)], geometry: geometry, mood: .sunroom, previous: voices)
        XCTAssertEqual(voices[0].trail.count, 1)

        // Same frame: no trail growth.
        voices = VoiceMapper.map(windows: [window(id: 1, frame: start)], geometry: geometry, mood: .sunroom, previous: voices)
        XCTAssertEqual(voices[0].trail.count, 1)

        for step in 1...30 {
            let frame = start.offsetBy(dx: CGFloat(step) * 30, dy: 0)
            voices = VoiceMapper.map(windows: [window(id: 1, frame: frame)], geometry: geometry, mood: .sunroom, previous: voices)
        }
        XCTAssertEqual(voices[0].trail.count, VoiceMapper.trailLimit)
        XCTAssertEqual(voices[0].trail.last?.x ?? -1, geometry.normalizedPoint(for: start.offsetBy(dx: 900, dy: 0)).x, accuracy: 0.0001)
    }

    func testTrailFadesAfterWindowStops() {
        let start = CGRect(x: 100, y: 100, width: 300, height: 200)
        var voices = VoiceMapper.map(windows: [window(id: 1, frame: start)], geometry: geometry, mood: .sunroom)
        for step in 1...8 {
            let frame = start.offsetBy(dx: CGFloat(step) * 40, dy: 0)
            voices = VoiceMapper.map(windows: [window(id: 1, frame: frame)], geometry: geometry, mood: .sunroom, previous: voices)
        }
        XCTAssertGreaterThan(voices[0].trail.count, 2)
        let stopped = start.offsetBy(dx: 320, dy: 0)
        // One scan at rest does not remove anything yet (idle 1 ... 9).
        for _ in 0..<9 {
            voices = VoiceMapper.map(windows: [window(id: 1, frame: stopped)], geometry: geometry, mood: .sunroom, previous: voices)
        }
        let beforeFade = voices[0].trail.count
        voices = VoiceMapper.map(windows: [window(id: 1, frame: stopped)], geometry: geometry, mood: .sunroom, previous: voices)
        XCTAssertLessThan(voices[0].trail.count, beforeFade, "Trail should begin fading after the idle threshold")
        for _ in 0..<30 {
            voices = VoiceMapper.map(windows: [window(id: 1, frame: stopped)], geometry: geometry, mood: .sunroom, previous: voices)
        }
        XCTAssertTrue(voices[0].trail.isEmpty, "Trail should disappear a few seconds after the window stops")
    }

    func testMapperCapsAtMaximumVoices() {
        var windows: [WindowInfo] = []
        for index in 0..<12 {
            let x = CGFloat(index) * 100
            windows.append(window(id: UInt32(index + 1), frame: CGRect(x: x, y: 100, width: 180, height: 140)))
        }
        let voices = VoiceMapper.map(windows: windows, geometry: geometry, mood: .deep)
        XCTAssertEqual(voices.count, WindowScanner.maximumVoices)
    }

    func testMapperPreservesColorAcrossMoodChange() {
        let w = window(id: 5, frame: CGRect(x: 400, y: 300, width: 300, height: 200))
        let sun = VoiceMapper.map(windows: [w], geometry: geometry, mood: .sunroom)
        let dusk = VoiceMapper.map(windows: [w], geometry: geometry, mood: .dusk)
        XCTAssertEqual(sun[0].colorIndex, dusk[0].colorIndex)
        XCTAssertEqual(sun[0].instrument, VoiceCharacter.instrument(forApp: "Safari", bundleIdentifier: "com.apple.Safari", mood: .sunroom))
        XCTAssertEqual(dusk[0].instrument, VoiceCharacter.instrument(forApp: "Safari", bundleIdentifier: "com.apple.Safari", mood: .dusk))
    }

    func testPanDescription() {
        let w = window(id: 5, frame: CGRect(x: 900, y: 200, width: 200, height: 100))
        let voice = VoiceMapper.map(windows: [w], geometry: geometry, mood: .sunroom)[0]
        XCTAssertEqual(voice.panDescription, "centre")
    }
}

final class WindowScannerTests: XCTestCase {
    private let geometry = DesktopGeometry(unionRect: CGRect(x: 0, y: 0, width: 2000, height: 1000))

    private func entry(
        number: UInt32 = 1,
        layer: Int = 0,
        alpha: Double = 1,
        pid: pid_t = 101,
        owner: String = "Finder",
        x: Double = 100,
        y: Double = 100,
        width: Double = 500,
        height: Double = 400
    ) -> [String: Any] {
        [
            kCGWindowNumber as String: number,
            kCGWindowLayer as String: layer,
            kCGWindowAlpha as String: alpha,
            kCGWindowOwnerPID as String: pid,
            kCGWindowOwnerName as String: owner,
            kCGWindowBounds as String: ["X": x, "Y": y, "Width": width, "Height": height]
        ]
    }

    private func regularAppPID() throws -> pid_t {
        let selfPID = ProcessInfo.processInfo.processIdentifier
        let excluded = WindowScanner.excludedBundleIDs
        guard let app = NSWorkspace.shared.runningApplications.first(where: {
            $0.activationPolicy == .regular
                && $0.processIdentifier != selfPID
                && $0.bundleIdentifier.map { !excluded.contains($0) } == true
        }) else {
            throw XCTSkip("No regular running app available to synthesize a WindowServer entry")
        }
        return app.processIdentifier
    }

    func testRejectsNonLayerZeroTinyAndOffscreenWindows() throws {
        let pid = try regularAppPID()
        let list: [[String: Any]] = [
            entry(number: 1, pid: pid, owner: "Finder"),
            entry(number: 2, layer: 25, pid: pid, owner: "Finder"),
            entry(number: 3, pid: pid, owner: "Finder", width: 50, height: 50),
            entry(number: 4, pid: pid, owner: "Finder", x: 5000, y: 5000)
        ]
        let windows = WindowScanner.windows(from: list, geometry: geometry, excludingPID: 999_999)
        XCTAssertEqual(windows.map(\.id), [1])
    }

    func testRejectsOwnProcessAndSystemChrome() throws {
        let realPID = try regularAppPID()
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let list: [[String: Any]] = [
            entry(number: 1, pid: ownPID, owner: "Finder"),
            entry(number: 2, pid: realPID, owner: "Dock", width: 1000, height: 60),
            entry(number: 3, pid: realPID, owner: "Window Server", width: 2000, height: 1000),
            entry(number: 4, pid: realPID, owner: "universalAccessAuthWarn"),
            entry(number: 5, alpha: 0.1, pid: realPID, owner: "Finder")
        ]
        let windows = WindowScanner.windows(from: list, geometry: geometry, excludingPID: ownPID)
        XCTAssertTrue(windows.isEmpty, "Unexpected windows: \(windows)")
    }

    func testSortsLargestFirstAndCapsAtEight() throws {
        let pid = try regularAppPID()
        var list: [[String: Any]] = []
        for index in 0..<10 {
            let size = Double(140 + index * 35)
            list.append(entry(number: UInt32(index + 1), pid: pid, owner: "Finder", x: 10, y: 10, width: size, height: size))
        }
        let windows = WindowScanner.windows(from: list, geometry: geometry, excludingPID: 999_999)
        XCTAssertEqual(windows.count, WindowScanner.maximumVoices)
        let areas = windows.map { $0.frame.width * $0.frame.height }
        XCTAssertEqual(areas, areas.sorted(by: >))
        XCTAssertEqual(windows.first?.id, 10)
    }
}

final class VoiceLayoutTests: XCTestCase {
    private func voice(id: UInt32, unit: CGPoint, app: String = "Safari", midi: Int = 60, pan: Double = 0) -> Voice {
        Voice(
            id: id,
            appName: app,
            bundleIdentifier: "com.example.\(app)",
            pid: 1,
            midi: midi,
            pan: pan,
            gain: 0.08,
            unitPoint: unit,
            colorIndex: 0,
            instrument: .bell,
            trail: [unit]
        )
    }

    func testSingleVoiceClampsInsideStage() {
        let voices = [voice(id: 1, unit: CGPoint(x: 0, y: 0))]
        let result = VoiceLayout.resolve(voices: voices, stageSize: CGSize(width: 800, height: 500))
        let point = result[1]!
        let metrics = VoiceLayout.metrics(for: voices[0])
        XCTAssertGreaterThanOrEqual(point.x, metrics.width / 2)
        XCTAssertGreaterThanOrEqual(point.y, metrics.height / 2)
    }

    func testOverlappingVoicesAreSeparated() {
        let voices = [
            voice(id: 1, unit: CGPoint(x: 0.5, y: 0.5)),
            voice(id: 2, unit: CGPoint(x: 0.5, y: 0.5)),
            voice(id: 3, unit: CGPoint(x: 0.5, y: 0.5))
        ]
        let stage = CGSize(width: 800, height: 500)
        let result = VoiceLayout.resolve(voices: voices, stageSize: stage)

        for i in 0..<voices.count {
            for j in (i + 1)..<voices.count {
                let a = result[voices[i].id]!
                let b = result[voices[j].id]!
                let ma = VoiceLayout.metrics(for: voices[i])
                let mb = VoiceLayout.metrics(for: voices[j])
                let separatedX = abs(a.x - b.x) >= (ma.width + mb.width) / 2 - 0.75
                let separatedY = abs(a.y - b.y) >= (ma.height + mb.height) / 2 - 0.75
                XCTAssertTrue(separatedX || separatedY, "Voices \(i) and \(j) still overlap: \(a) \(b)")
            }
        }
    }

    func testSeparatedVoicesStayInsideStage() {
        var voices: [Voice] = []
        for index in 0..<8 {
            voices.append(voice(id: UInt32(index + 1), unit: CGPoint(x: 0.5, y: 0.5), app: "App\(index)"))
        }
        let stage = CGSize(width: 900, height: 600)
        let result = VoiceLayout.resolve(voices: voices, stageSize: stage)
        for voice in voices {
            let point = result[voice.id]!
            let m = VoiceLayout.metrics(for: voice)
            XCTAssertGreaterThanOrEqual(point.x, m.width / 2 - 0.01)
            XCTAssertLessThanOrEqual(point.x, stage.width - m.width / 2 + 0.01)
            XCTAssertGreaterThanOrEqual(point.y, m.height / 2 - 0.01)
            XCTAssertLessThanOrEqual(point.y, stage.height - m.height / 2 + 0.01)
        }
    }

    func testResolverIsDeterministic() {
        let voices = [
            voice(id: 1, unit: CGPoint(x: 0.4, y: 0.4)),
            voice(id: 2, unit: CGPoint(x: 0.41, y: 0.4)),
            voice(id: 3, unit: CGPoint(x: 0.42, y: 0.41))
        ]
        let a = VoiceLayout.resolve(voices: voices, stageSize: CGSize(width: 800, height: 500))
        let b = VoiceLayout.resolve(voices: voices, stageSize: CGSize(width: 800, height: 500))
        XCTAssertEqual(a, b)
    }
}
