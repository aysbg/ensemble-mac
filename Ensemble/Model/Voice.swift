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
    /// Consecutive scans with no movement. Used to let the comet tail fade
    /// away a moment after the window stops.
    var trailIdleTicks: Int = 0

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
    static let trailLimit = 24
    static let trailIdleTicksBeforeFade = 9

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

            let previousVoice = previousByID[window.id]
            var trail: [CGPoint]
            var idle: Int

            if let previousVoice {
                trail = previousVoice.trail
                idle = previousVoice.trailIdleTicks
                let reference = trail.last ?? previousVoice.unitPoint
                let dx = reference.x - unit.x
                let dy = reference.y - unit.y
                let moved = dx * dx + dy * dy > 0.000004

                if moved {
                    if trail.isEmpty {
                        // The old comet tail has faded. Start a new one from the
                        // last known point so the first movement is visible.
                        trail = [previousVoice.unitPoint]
                    }
                    trail.append(unit)
                    idle = 0
                } else if trail.isEmpty {
                    // Canonical resting state. Keeping idle at zero here is
                    // important: it makes a static voice compare equal scan
                    // after scan, so the UI and audio targets stay untouched.
                    idle = 0
                } else {
                    idle += 1
                    if idle > trailIdleTicksBeforeFade {
                        trail.removeFirst()
                        if trail.isEmpty {
                            idle = 0
                        }
                    }
                }
            } else {
                trail = [unit]
                idle = 0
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
                    trail: trail,
                    trailIdleTicks: idle
                )
            )
        }
        return out
    }
}
