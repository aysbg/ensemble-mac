import AVFoundation
import Foundation

// MARK: - Targets

struct VoiceTarget: Equatable, Sendable {
    var id: UInt32
    var midi: Int
    var pan: Float
    var gain: Float
    var instrument: Instrument
    var audible: Bool

    static let silent = VoiceTarget(
        id: 0,
        midi: 60,
        pan: 0,
        gain: 0,
        instrument: .pad,
        audible: false
    )

    static func targets(for voices: [Voice], soloedID: UInt32?) -> [VoiceTarget] {
        voices.map { voice in
            let audible = soloedID == nil || soloedID == voice.id
            return VoiceTarget(
                id: voice.id,
                midi: voice.midi,
                pan: Float(voice.pan),
                gain: Float(voice.gain),
                instrument: voice.instrument,
                audible: audible
            )
        }
    }
}

// MARK: - Renderer

/// Real-time additive synth. One slot per window voice. All storage used by the
/// render block is preallocated; the only synchronization is a short unfair lock
/// while copying the latest target list.
final class SynthRenderer {
    static let maxVoices = 12

    private struct Partials {
        var a: Float
        var b: Float
        var c: Float
        var d: Float

        init(_ tuple: (Float, Float, Float, Float)) {
            a = tuple.0
            b = tuple.1
            c = tuple.2
            d = tuple.3
        }
    }

    private struct Slot {
        var isActive = false
        var id: UInt32 = 0
        var env: Float = 0
        var targetEnv: Float = 0

        var freq: Float = 0
        var targetFreq: Float = 0
        // Constant-power pan gains, smoothed per sample. Kept as gains so the
        // render loop does not need cos/sin for panning on every sample.
        var leftGain: Float = 0.70710678
        var rightGain: Float = 0.70710678
        var targetLeftGain: Float = 0.70710678
        var targetRightGain: Float = 0.70710678
        var gain: Float = 0
        var targetGain: Float = 0
        var audible: Float = 1
        var targetAudible: Float = 1

        var phase: Float = 0
        var vibratoPhase: Float = 0
        var vibratoRate: Float = 0.6
        var vibratoDepth: Float = 0.001

        var shimmerPhase: Float = 0
        var shimmerRate: Float = 0.2
        var shimmerDepth: Float = 0.05

        var partials = Partials((1, 0, 0, 0))
        var targetPartials = Partials((1, 0, 0, 0))
    }

    private let lock = NSLock()
    private var pending = [VoiceTarget](repeating: .silent, count: SynthRenderer.maxVoices)
    private var pendingCount = 0

    private var snapshot = [VoiceTarget](repeating: .silent, count: SynthRenderer.maxVoices)
    private var slots = [Slot](repeating: Slot(), count: SynthRenderer.maxVoices)

    /// Called from the main thread whenever the window set, mood, or solo changes.
    func update(targets: [VoiceTarget]) {
        lock.lock()
        let count = min(targets.count, SynthRenderer.maxVoices)
        for index in 0..<count {
            pending[index] = targets[index]
        }
        pendingCount = count
        lock.unlock()
    }

    private func snapshotTargets() -> Int {
        lock.lock()
        let count = pendingCount
        for index in 0..<count {
            snapshot[index] = pending[index]
        }
        lock.unlock()
        return count
    }

    /// Renders `frames` stereo frames into `abl`.
    func render(
        frames: Int,
        abl: UnsafeMutablePointer<AudioBufferList>,
        sampleRate: Float
    ) -> OSStatus {
        let buffers = UnsafeMutableAudioBufferListPointer(abl)
        guard frames > 0, buffers.count >= 1,
              let leftRaw = buffers[0].mData else { return noErr }
        let left = leftRaw.assumingMemoryBound(to: Float.self)
        let right: UnsafeMutablePointer<Float>?
        if buffers.count >= 2, let rightRaw = buffers[1].mData {
            right = rightRaw.assumingMemoryBound(to: Float.self)
        } else {
            right = nil
        }

        let count = snapshotTargets()
        let sr = max(sampleRate, 8_000)

        // Parameter smoothing coefficients. All are one-pole filters except the
        // linear attack/release envelope.
        let attackStep = 1.0 / (1.35 * sr)
        let releaseStep = 1.0 / (1.9 * sr)
        let freqSmoothing = 1.0 - exp(-1.0 / (0.085 * sr))
        let panSmoothing = 1.0 - exp(-1.0 / (0.12 * sr))
        let gainSmoothing = 1.0 - exp(-1.0 / (0.16 * sr))
        let partialSmoothing = 1.0 - exp(-1.0 / (0.11 * sr))
        let twoPi = Float.pi * 2.0

        slots.withUnsafeMutableBufferPointer { slotBuffer in
            // Every active slot is assumed to end this block unless a target says otherwise.
            for index in 0..<slotBuffer.count where slotBuffer[index].isActive {
                slotBuffer[index].targetEnv = 0
            }

            func apply(_ target: VoiceTarget, to slot: inout Slot, fresh: Bool) {
                let midi = Float(target.midi)
                let targetFreq = 440.0 * powf(2.0, (midi - 69.0) / 12.0)
                let partials = Partials(target.instrument.partials)

                slot.targetEnv = 1
                slot.targetFreq = targetFreq
                let pan = min(max(target.pan, -1), 1)
                let angle = (pan + 1.0) * Float.pi / 4.0
                slot.targetLeftGain = cos(angle)
                slot.targetRightGain = sin(angle)
                slot.targetGain = max(0, target.gain)
                slot.targetAudible = target.audible ? 1 : 0
                slot.targetPartials = partials
                slot.vibratoRate = target.instrument.vibratoRate
                slot.vibratoDepth = target.instrument.vibratoDepth
                slot.shimmerRate = target.instrument.shimmerRate
                slot.shimmerDepth = target.instrument.shimmerDepth

                if fresh {
                    slot.isActive = true
                    slot.id = target.id
                    slot.env = 0
                    slot.freq = targetFreq
                    slot.leftGain = slot.targetLeftGain
                    slot.rightGain = slot.targetRightGain
                    slot.gain = slot.targetGain
                    slot.audible = slot.targetAudible
                    slot.partials = partials
                    slot.phase = 0
                    slot.vibratoPhase = 0
                    slot.shimmerPhase = 0
                }
            }

            // Match existing voices, then allocate free slots for new ones.
            for targetIndex in 0..<count {
                let target = snapshot[targetIndex]
                var matched = false
                for index in 0..<slotBuffer.count where slotBuffer[index].isActive && slotBuffer[index].id == target.id {
                    apply(target, to: &slotBuffer[index], fresh: false)
                    matched = true
                    break
                }
                if matched { continue }

                if let freeIndex = (0..<slotBuffer.count).first(where: { !slotBuffer[$0].isActive }) {
                    apply(target, to: &slotBuffer[freeIndex], fresh: true)
                } else if let quietIndex = (0..<slotBuffer.count).first(where: { slotBuffer[$0].env < 0.0002 }) {
                    apply(target, to: &slotBuffer[quietIndex], fresh: true)
                }
            }

            // Render.
            for frame in 0..<frames {
                var leftSample: Float = 0
                var rightSample: Float = 0

                for index in 0..<slotBuffer.count {
                    guard slotBuffer[index].isActive else { continue }
                    var slot = slotBuffer[index]

                    // Envelope.
                    if slot.targetEnv > slot.env {
                        slot.env = min(slot.targetEnv, slot.env + attackStep)
                    } else {
                        slot.env = max(slot.targetEnv, slot.env - releaseStep)
                    }

                    // Smooth continuous parameters.
                    slot.freq += (slot.targetFreq - slot.freq) * freqSmoothing
                    slot.leftGain += (slot.targetLeftGain - slot.leftGain) * panSmoothing
                    slot.rightGain += (slot.targetRightGain - slot.rightGain) * panSmoothing
                    slot.gain += (slot.targetGain - slot.gain) * gainSmoothing
                    slot.audible += (slot.targetAudible - slot.audible) * panSmoothing
                    slot.partials.a += (slot.targetPartials.a - slot.partials.a) * partialSmoothing
                    slot.partials.b += (slot.targetPartials.b - slot.partials.b) * partialSmoothing
                    slot.partials.c += (slot.targetPartials.c - slot.partials.c) * partialSmoothing
                    slot.partials.d += (slot.targetPartials.d - slot.partials.d) * partialSmoothing

                    // Vibrato and shimmer are computed once per voice per frame.
                    slot.vibratoPhase += twoPi * slot.vibratoRate / sr
                    if slot.vibratoPhase > twoPi { slot.vibratoPhase -= twoPi }
                    let vibrato = 1.0 + slot.vibratoDepth * sin(slot.vibratoPhase)

                    slot.shimmerPhase += twoPi * slot.shimmerRate / sr
                    if slot.shimmerPhase > twoPi { slot.shimmerPhase -= twoPi }
                    let shimmer = 1.0 + slot.shimmerDepth * sin(slot.shimmerPhase)

                    slot.phase += twoPi * slot.freq * vibrato / sr
                    if slot.phase > twoPi { slot.phase -= twoPi }

                    // Four harmonics from one sin/cos pair. sin(2x), sin(3x)
                    // and sin(4x) use the standard multiple-angle identities,
                    // cutting the per-voice trig cost in half versus four sinf
                    // calls while producing the same additive waveform.
                    let s1 = sin(slot.phase)
                    let c1 = cos(slot.phase)
                    let s2 = 2.0 * s1 * c1
                    let s3 = s1 * (3.0 - 4.0 * s1 * s1)
                    let s4 = 2.0 * s2 * (1.0 - 2.0 * s1 * s1)
                    let wave = slot.partials.a * s1
                        + slot.partials.b * s2
                        + slot.partials.c * s3
                        + slot.partials.d * s4

                    let amp = slot.env * slot.gain * slot.audible * shimmer
                    if amp > 0.00001 || slot.env > 0 {
                        leftSample += wave * amp * slot.leftGain
                        rightSample += wave * amp * slot.rightGain
                    }

                    if slot.targetEnv == 0, slot.env <= 0.00001 {
                        slot.isActive = false
                    }
                    slotBuffer[index] = slot
                }

                // Soft saturation keeps dense ensembles from clipping.
                let softLeft = tanhf(leftSample * 1.12) * 0.88
                let softRight = tanhf(rightSample * 1.12) * 0.88
                left[frame] = softLeft
                if let right {
                    right[frame] = softRight
                } else {
                    // Mono fallback: fold stereo to mono.
                    left[frame] = (softLeft + softRight) * 0.5
                }
            }
        }
        return noErr
    }
}

// MARK: - Engine

final class SynthEngine {
    private let engine = AVAudioEngine()
    private let reverb = AVAudioUnitReverb()
    private let renderer = SynthRenderer()

    private var sourceNode: AVAudioSourceNode?
    private var format: AVAudioFormat
    private var configurationObserver: NSObjectProtocol?
    private var setupError: Error?

    private(set) var isRunning = false
    private(set) var outputVolume: Float = 0.7

    /// Called on the main thread if the engine could not be (re)started.
    var onError: ((String) -> Void)?

    init() {
        let hardwareFormat = engine.outputNode.inputFormat(forBus: 0)
        if hardwareFormat.sampleRate > 0, hardwareFormat.channelCount > 0 {
            format = hardwareFormat
        } else if let fallback = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2) {
            format = fallback
        } else {
            format = hardwareFormat
        }

        let renderer = self.renderer
        let sampleRate = Float(format.sampleRate)
        let node = AVAudioSourceNode(format: format) { _, _, frameCount, abl -> OSStatus in
            renderer.render(frames: Int(frameCount), abl: abl, sampleRate: sampleRate)
        }
        sourceNode = node

        engine.attach(node)
        engine.attach(reverb)
        reverb.loadFactoryPreset(.largeHall)
        reverb.wetDryMix = 27

        do {
            try engine.connectNode(node, to: reverb, format: format)
            try engine.connectNode(reverb, to: engine.mainMixerNode, format: format)
            engine.prepare()
        } catch {
            setupError = error
        }

        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: .main
        ) { [weak self] _ in
            self?.restartAfterConfigurationChange()
        }
    }

    deinit {
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
        }
        engine.stop()
    }

    func start() throws {
        if let setupError { throw setupError }
        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                isRunning = false
                throw error
            }
        }
        isRunning = engine.isRunning
        engine.mainMixerNode.outputVolume = outputVolume
    }

    func stop() {
        if engine.isRunning { engine.stop() }
        isRunning = false
    }

    func setOutputVolume(_ volume: Float) {
        outputVolume = min(max(volume, 0), 1)
        if engine.isRunning {
            engine.mainMixerNode.outputVolume = outputVolume
        }
    }

    func update(targets: [VoiceTarget]) {
        renderer.update(targets: targets)
    }

    private func restartAfterConfigurationChange() {
        guard engine.isRunning else {
            // The graph can survive a device change; try once to resume.
            do {
                try engine.start()
                isRunning = true
                engine.mainMixerNode.outputVolume = outputVolume
            } catch {
                isRunning = false
                onError?(error.localizedDescription)
            }
            return
        }
        // Some device changes leave the engine marked running but silent. A
        // stop/start cycle re-arms the output unit.
        engine.stop()
        do {
            try engine.start()
            isRunning = true
            engine.mainMixerNode.outputVolume = outputVolume
        } catch {
            isRunning = false
            onError?(error.localizedDescription)
        }
    }
}
