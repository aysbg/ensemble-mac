import CoreGraphics
import Foundation

/// One window turned into a musical voice.
struct Voice: Identifiable, Equatable, Sendable {
    let id: UInt32
    let appName: String
    let bundleIdentifier: String?
    let pid: pid_t

    /// MIDI note after scale quantization.
    var midi: Int
    /// Stereo position, -1 (left) … +1 (right).
    var pan: Double
    /// Linear gain target, 0…1.
    var gain: Double
    /// Normalized center in the desktop (x: left→right, y: top→bottom).
    var unitPoint: CGPoint
    /// Index into the theme's voice palette.
    var colorIndex: Int
    var instrument: Instrument
    /// Recent normalized positions, oldest first, newest last.
    var trail: [CGPoint]

    var noteName: String { MusicTheory.noteName(forMIDI: midi) }

    /// Human-readable stereo placement, e.g. "38% left".
    var panDescription: String {
        let percent = Int((abs(pan) * 100).rounded())
        if percent <= 1 { return "centre" }
        return pan < 0 ? "\(percent)% left" : "\(percent)% right"
    }

    /// 0…1 body value for the inspector.
    var bodyAmount: Double {
        min(max((gain - 0.035) / 0.115, 0), 1)
    }

    var trailPoints: [CGPoint] { trail }
}

enum VoiceMapper {
    static let trailLimit = 12

    static func map(
        windows: [WindowInfo],
        geometry: DesktopGeometry,
        mood: Mood,
        previous: [Voice] = []
    ) -> [Voice] {
        var previousByID: [UInt32: Voice] = [:]
        for voice in previous { previousByID[voice.id] = voice }

        var out: [Voice] = []
        for window in windows.prefix(WindowScanner.maximumVoices) {
            let unit = geometry.normalizedPoint(for: window.frame)
            let pitch = 1.0 - Double(unit.y)
            let midi = mood.midi(forNormalizedPitch: pitch)
            let pan = min(max(Double(unit.x) * 2.0 - 1.0, -0.92), 0.92)
            let area = geometry.normalizedArea(for: window.frame)
            let gain = min(0.15, 0.035 + 0.115 * sqrt(max(area, 0)))
            let color = VoiceCharacter.colorIndex(
                forApp: window.appName,
                bundleIdentifier: window.bundleIdentifier
            )
            let instrument = VoiceCharacter.instrument(
                forApp: window.appName,
                bundleIdentifier: window.bundleIdentifier,
                mood: mood
            )

            var trail = previousByID[window.id]?.trail ?? []
            if let last = trail.last {
                let dx = last.x - unit.x
                let dy = last.y - unit.y
                if dx * dx + dy * dy > 0.000004 {
                    trail.append(unit)
                }
            } else {
                trail = [unit]
            }
            if trail.count > trailLimit {
                trail.removeFirst(trail.count - trailLimit)
            }

            out.append(
                Voice(
                    id: window.id,
                    appName: window.appName,
                    bundleIdentifier: window.bundleIdentifier,
                    pid: window.pid,
                    midi: midi,
                    pan: pan,
                    gain: gain,
                    unitPoint: unit,
                    colorIndex: color,
                    instrument: instrument,
                    trail: trail
                )
            )
        }
        return out
    }
}
