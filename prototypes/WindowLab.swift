import AVFoundation
import CoreGraphics
import Foundation

struct Win { let owner: String; let x: Double; let y: Double; let w: Double; let h: Double }

func windows() -> [Win] {
    let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] ?? []
    var out: [Win] = []
    for w in list {
        guard (w[kCGWindowLayer as String] as? Int ?? -1) == 0 else { continue }
        let owner = w[kCGWindowOwnerName as String] as? String ?? "?"
        let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
        let x = b["X"] as? Double ?? 0, y = b["Y"] as? Double ?? 0
        let ww = b["Width"] as? Double ?? 0, hh = b["Height"] as? Double ?? 0
        guard ww > 120, hh > 80, owner != "WindowLab" else { continue }
        out.append(Win(owner: owner, x: x, y: y, w: ww, h: hh))
    }
    return out
}

let scale = [0, 2, 4, 7, 9].map { Double($0) }
func midiFor(y: Double, h: Double) -> Double {
    let ny = 1.0 - min(max(y / h, 0), 1)
    let idx = Int(round(ny * 8))
    let deg = idx / 5, semis = Int(scale[idx % 5])
    return 50 + Double(deg * 12 + semis)
}
func freq(_ midi: Double) -> Double { 440 * pow(2, (midi - 69) / 12) }

enum Mode: String { case ensemble, harp }
let args = CommandLine.arguments
let mode = Mode(rawValue: args.count > 1 ? args[1] : "ensemble") ?? .ensemble
let outPath = args.count > 2 ? args[2] : "prototypes/\(mode.rawValue).wav"
let wins = windows()
let screenH = Double(CGDisplayBounds(CGMainDisplayID()).height)
let screenW = Double(CGDisplayBounds(CGMainDisplayID()).width)
print("mode=\(mode.rawValue) windows=\(wins.count) screen=\(Int(screenW))x\(Int(screenH))")

let sr = 48000.0
let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2)!
let engine = AVAudioEngine()
let src = AVAudioSourceNode(format: fmt) { _, _, frames, abl in
    let bufs = UnsafeMutableAudioBufferListPointer(abl)
    for i in 0..<Int(frames) {
        for b in bufs { UnsafeMutableBufferPointer<Float>(b)[i] = 0 }
    }
    return noErr
}
// We render offline by replacing the source with a custom block that has state.
final class Synth {
    struct Voice { let f: Double; let pan: Double; let amp: Double; let kind: Int; var phase: Double = 0; var lfo: Double = 0 }
    var voices: [Voice] = []
    var plucks: [(f: Double, pan: Double, t: Double)] = []
    let duration: Double
    var time: Double = 0
    init(duration: Double) { self.duration = duration }
    func render(frames: Int, abl: UnsafeMutablePointer<AudioBufferList>) -> OSStatus {
        let bufs = UnsafeMutableAudioBufferListPointer(abl)
        let L = bufs.count > 0 ? UnsafeMutableBufferPointer<Float>(bufs[0]) : nil
        let R = bufs.count > 1 ? UnsafeMutableBufferPointer<Float>(bufs[1]) : L
        for i in 0..<frames {
            let t = time
            var l = 0.0, r = 0.0
            for vi in voices.indices {
                var v = voices[vi]
                let env = min(1.0, t / 1.2) * min(1.0, max(0.0, (duration - t) / 1.5))
                let s = sin(v.phase) * 0.6 + sin(v.phase * 2) * 0.15
                l += s * env * v.amp * cos((v.pan + 1) * .pi / 4)
                r += s * env * v.amp * sin((v.pan + 1) * .pi / 4)
                v.phase += 2 * .pi * v.f / sr
                voices[vi].phase = v.phase
            }
            for p in plucks where p.t <= t && t < p.t + 1.5 {
                let dt = t - p.t
                let env = exp(-dt * 3.5)
                let s = sin(2 * .pi * p.f * dt) * env * 0.18
                l += s * cos((p.pan + 1) * .pi / 4)
                r += s * sin((p.pan + 1) * .pi / 4)
            }
            L?[i] = Float(l)
            R?[i] = Float(r)
            time += 1 / sr
        }
        return noErr
    }
}

let synth = Synth(duration: mode == .ensemble ? 6.0 : 8.0)
if mode == .ensemble {
    let sorted = wins.prefix(8)
    for (i, w) in sorted.enumerated() {
        let m = midiFor(y: w.y, h: screenH)
        let pan = (w.x + w.w / 2) / screenW * 2 - 1
        let amp = min(0.16, 0.05 + (w.w * w.h) / (screenW * screenH) * 0.14)
        synth.voices.append(.init(f: freq(m), pan: pan, amp: amp, kind: i % 3))
        print("voice \(w.owner): midi=\(String(format: "%.1f", m)) pan=\(String(format: "%+.2f", pan)) amp=\(String(format: "%.3f", amp))")
    }
} else {
    // simulate a cursor sweep and pluck windows as it crosses them
    let steps = 160
    for s in 0...steps {
        let x = screenW * Double(s) / Double(steps)
        let y = screenH * 0.45
        for w in wins where x >= w.x && x < w.x + w.w && y >= w.y && y < w.y + w.h {
            let t = Double(s) / Double(steps) * 7.0
            if !synth.plucks.contains(where: { abs($0.t - t) < 0.02 && abs($0.f - freq(midiFor(y: w.y, h: screenH))) < 0.1 }) {
                let m = midiFor(y: w.y, h: screenH)
                let pan = (x / screenW) * 2 - 1
                synth.plucks.append((freq(m), pan, t))
                print("pluck \(w.owner) at t=\(String(format: "%.2f", t)) midi=\(String(format: "%.1f", m))")
            }
        }
    }
}
let src2 = AVAudioSourceNode(format: fmt) { _, _, frames, abl in synth.render(frames: Int(frames), abl: abl) }
engine.attach(src2)
let reverb = AVAudioUnitReverb()
reverb.loadFactoryPreset(.largeHall)
reverb.wetDryMix = 25
engine.attach(reverb)
try engine.connectNode(src2, to: reverb, format: fmt)
try engine.connectNode(reverb, to: engine.mainMixerNode, format: fmt)
let total = AVAudioFrameCount(sr * synth.duration)
let maxFrames: AVAudioFrameCount = 4096
try engine.enableManualRenderingMode(.offline, format: fmt, maximumFrameCount: maxFrames)
try engine.start()
var outFile: AVAudioFile? = try AVAudioFile(forWriting: URL(fileURLWithPath: outPath), settings: fmt.settings, commonFormat: .pcmFormatFloat32, interleaved: false)
let buf = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: maxFrames)!
var rendered: AVAudioFrameCount = 0
while rendered < total {
    let n = min(maxFrames, total - rendered)
    let status = try engine.renderOffline(n, to: buf)
    guard status == .success else { print("render status \(status)"); break }
    try outFile?.write(from: buf)
    rendered += n
}
engine.stop()
outFile = nil
print("wrote \(outPath) frames=\(rendered) duration=\(Double(rendered)/sr)s")
