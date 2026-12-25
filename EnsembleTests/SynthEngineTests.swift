import AVFoundation
import XCTest
@testable import Ensemble

final class SynthEngineTests: XCTestCase {
    private let sampleRate: Double = 48_000

    private func makeFormat() -> AVAudioFormat {
        AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!
    }

    /// Renders directly through SynthRenderer into an AVAudioPCMBuffer and
    /// returns both channels. No audio device is needed.
    private func render(
        _ renderer: SynthRenderer,
        frames: Int
    ) -> (left: [Float], right: [Float]) {
        let format = makeFormat()
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames))!
        buffer.frameLength = AVAudioFrameCount(frames)
        let status = renderer.render(
            frames: frames,
            abl: buffer.mutableAudioBufferList,
            sampleRate: Float(sampleRate)
        )
        XCTAssertEqual(status, noErr)
        let channel = buffer.floatChannelData!
        let left = Array(UnsafeBufferPointer(start: channel[0], count: frames))
        let right = Array(UnsafeBufferPointer(start: channel[1], count: frames))
        return (left, right)
    }

    private func rms(_ samples: [Float]) -> Double {
        guard !samples.isEmpty else { return 0 }
        let sum = samples.reduce(0.0) { $0 + Double($1) * Double($1) }
        return sqrt(sum / Double(samples.count))
    }

    func testRendererIsSilentWithoutTargets() {
        let renderer = SynthRenderer()
        let out = render(renderer, frames: 4096)
        XCTAssertEqual(out.left, [Float](repeating: 0, count: 4096))
        XCTAssertEqual(out.right, [Float](repeating: 0, count: 4096))
    }

    func testRendererProducesSignalAndFadesOut() {
        let renderer = SynthRenderer()
        renderer.update(targets: [
            VoiceTarget(id: 1, midi: 69, pan: 0, gain: 0.12, instrument: .bell, audible: true)
        ])

        var left: [Float] = []
        var right: [Float] = []
        for _ in 0..<48 {
            let block = render(renderer, frames: 1024)
            left.append(contentsOf: block.left)
            right.append(contentsOf: block.right)
        }
        XCTAssertGreaterThan(rms(left), 0.005)
        XCTAssertGreaterThan(rms(right), 0.005)

        renderer.update(targets: [])
        var tailLeft: [Float] = []
        for _ in 0..<160 { // 3.4 seconds: release is 1.9 seconds.
            let block = render(renderer, frames: 1024)
            tailLeft.append(contentsOf: block.left)
        }
        let last = Array(tailLeft.suffix(4800))
        XCTAssertLessThan(rms(last), 0.0001, "Voice should be inaudible after release")
    }

    func testPanHardLeftAndHardRight() {
        let renderer = SynthRenderer()
        renderer.update(targets: [
            VoiceTarget(id: 1, midi: 69, pan: -1, gain: 0.12, instrument: .pad, audible: true)
        ])
        let left = render(renderer, frames: 24_000)
        XCTAssertGreaterThan(rms(left.left), 0.005)
        XCTAssertLessThan(rms(left.right), 0.000001)

        let rightRenderer = SynthRenderer()
        rightRenderer.update(targets: [
            VoiceTarget(id: 2, midi: 69, pan: 1, gain: 0.12, instrument: .pad, audible: true)
        ])
        let right = render(rightRenderer, frames: 24_000)
        XCTAssertLessThan(rms(right.left), 0.000001)
        XCTAssertGreaterThan(rms(right.right), 0.005)
    }

    func testMutedTargetStaysSilent() {
        let renderer = SynthRenderer()
        renderer.update(targets: [
            VoiceTarget(id: 1, midi: 69, pan: 0, gain: 0.12, instrument: .bell, audible: false)
        ])
        let out = render(renderer, frames: 24_000)
        XCTAssertLessThan(rms(out.left), 0.000001)
        XCTAssertLessThan(rms(out.right), 0.000001)
    }

    func testSoloAudibilityTargets() {
        let voices = [
            Voice(id: 1, appName: "A", bundleIdentifier: nil, pid: 1, midi: 60, pan: 0, gain: 0.1, unitPoint: .zero, colorIndex: 0, instrument: .bell, trail: []),
            Voice(id: 2, appName: "B", bundleIdentifier: nil, pid: 2, midi: 62, pan: 0, gain: 0.1, unitPoint: .zero, colorIndex: 0, instrument: .bell, trail: [])
        ]
        let all = VoiceTarget.targets(for: voices, soloedID: nil)
        XCTAssertTrue(all.allSatisfy(\.audible))

        let solo = VoiceTarget.targets(for: voices, soloedID: 2)
        XCTAssertFalse(solo[0].audible)
        XCTAssertTrue(solo[1].audible)
    }

    func testEngineStartsAndStops() throws {
        let engine = SynthEngine()
        engine.update(targets: [
            VoiceTarget(id: 1, midi: 64, pan: 0, gain: 0.05, instrument: .glass, audible: true)
        ])
        do {
            try engine.start()
        } catch {
            throw XCTSkip("No usable audio output on this test machine: \(error)")
        }
        XCTAssertTrue(engine.isRunning)
        engine.setOutputVolume(0.4)
        XCTAssertEqual(engine.outputVolume, 0.4, accuracy: 0.0001)
        engine.stop()
        XCTAssertFalse(engine.isRunning)
    }
}
