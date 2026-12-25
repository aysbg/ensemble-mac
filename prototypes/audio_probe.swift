import AVFoundation
import Foundation

let engine = AVAudioEngine()
let output = engine.outputNode
let format = output.inputFormat(forBus: 0)
print("output format:", format)
let sampleRate = format.sampleRate
var phase: Double = 0
let freq: Double = 220.0
let src = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
    let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
    for frame in 0..<Int(frameCount) {
        let value = Float(sin(phase) * 0.08)
        phase += 2.0 * Double.pi * freq / sampleRate
        if phase > 2.0 * Double.pi { phase -= 2.0 * Double.pi }
        for buffer in abl {
            let buf = UnsafeMutableBufferPointer<Float>(buffer)
            buf[frame] = value
        }
    }
    return noErr
}
engine.attach(src)
engine.connect(src, to: engine.mainMixerNode, format: format)
engine.mainMixerNode.outputVolume = 0.5
do {
    try engine.start()
    print("engine started, running=\(engine.isRunning)")
    Thread.sleep(forTimeInterval: 1.0)
    engine.stop()
    print("engine stopped")
} catch {
    print("engine error:", error)
    exit(1)
}
