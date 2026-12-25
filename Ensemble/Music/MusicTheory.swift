import Foundation

// MARK: - Notes

enum MusicTheory {
    private static let names = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]

    static func noteName(forMIDI midi: Int) -> String {
        guard midi >= 0 else { return "—" }
        let name = names[midi % 12]
        let octave = midi / 12 - 1
        return "\(name)\(octave)"
    }

    static func frequency(forMIDI midi: Int) -> Double {
        440.0 * pow(2.0, Double(midi - 69) / 12.0)
    }
}

// MARK: - Instruments

enum Instrument: Int, CaseIterable, Codable, Sendable {
    case bell
    case glass
    case piano
    case strings
    case pad
    case mallet
    case pluck
    case drone
    case bass

    /// Harmonic amplitudes for partials 1...4.
    var partials: (Float, Float, Float, Float) {
        switch self {
        case .bell:    return (1.00, 0.34, 0.18, 0.07)
        case .glass:   return (1.00, 0.12, 0.27, 0.05)
        case .piano:   return (1.00, 0.46, 0.20, 0.09)
        case .strings: return (0.82, 0.50, 0.32, 0.18)
        case .pad:     return (1.00, 0.25, 0.12, 0.05)
        case .mallet:  return (1.00, 0.10, 0.34, 0.04)
        case .pluck:   return (1.00, 0.55, 0.25, 0.12)
        case .drone:   return (1.00, 0.20, 0.06, 0.02)
        case .bass:    return (1.00, 0.36, 0.09, 0.03)
        }
    }

    /// Slow pitch vibrato depth as a fraction of frequency.
    var vibratoDepth: Float {
        switch self {
        case .bell: return 0.0006
        case .glass: return 0.0008
        case .piano: return 0.0005
        case .strings: return 0.0032
        case .pad: return 0.0018
        case .mallet: return 0.0004
        case .pluck: return 0.0004
        case .drone: return 0.0012
        case .bass: return 0.0004
        }
    }

    var vibratoRate: Float {
        switch self {
        case .strings: return 4.7
        case .pad: return 0.23
        case .drone: return 0.11
        case .bell, .glass, .piano, .mallet, .pluck, .bass: return 0.6
        }
    }

    /// Slow amplitude shimmer depth. 0 = none.
    var shimmerDepth: Float {
        switch self {
        case .bell: return 0.05
        case .glass: return 0.07
        case .piano: return 0.04
        case .strings: return 0.10
        case .pad: return 0.12
        case .mallet: return 0.04
        case .pluck: return 0.06
        case .drone: return 0.14
        case .bass: return 0.03
        }
    }

    var shimmerRate: Float {
        switch self {
        case .strings, .pad: return 0.13
        case .drone: return 0.07
        case .bell, .glass, .piano, .mallet, .pluck, .bass: return 0.21
        }
    }
}

// MARK: - Moods

enum Mood: String, CaseIterable, Codable, Identifiable, Sendable {
    case sunroom
    case dusk
    case deep
    case playful

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sunroom: return "Sunroom"
        case .dusk: return "Dusk"
        case .deep: return "Deep"
        case .playful: return "Playful"
        }
    }

    var subtitle: String {
        switch self {
        case .sunroom: return "bright bells, glass, open air"
        case .dusk: return "warm strings, slow tide"
        case .deep: return "low drones, felt piano"
        case .playful: return "mallets, plucks, quick light"
        }
    }

    /// Root MIDI note of the lowest scale degree.
    var rootMIDI: Int {
        switch self {
        case .sunroom: return 50   // D3
        case .dusk:    return 45   // A2
        case .deep:    return 43   // G2
        case .playful: return 55   // G3
        }
    }

    /// Semitone offsets within one octave. All moods are pentatonic on purpose:
    /// any combination of windows is consonant.
    var intervals: [Int] {
        switch self {
        case .sunroom: return [0, 2, 4, 7, 9]   // major pentatonic
        case .dusk:    return [0, 3, 5, 7, 10]  // minor pentatonic
        case .deep:    return [0, 3, 5, 7, 10]  // minor pentatonic
        case .playful: return [0, 2, 4, 7, 9]   // major pentatonic
        }
    }

    var octaves: Int {
        // Three octaves keeps the top of the field in a musical register:
        // D6, A5, G5, G6 for the four moods. Four octaves pushed the top
        // voices to D7/A6, which is piercing in practice.
        return 3
    }

    var instruments: [Instrument] {
        switch self {
        case .sunroom: return [.bell, .glass, .piano, .mallet]
        case .dusk:    return [.strings, .piano, .glass, .pad]
        case .deep:    return [.drone, .piano, .bass, .pad]
        case .playful: return [.mallet, .pluck, .bell, .glass]
        }
    }

    /// Human scale name for the program-note prompt and inspector.
    var scaleName: String {
        switch self {
        case .sunroom: return "D major pentatonic"
        case .dusk:    return "A minor pentatonic"
        case .deep:    return "G minor pentatonic"
        case .playful: return "G major pentatonic"
        }
    }

    /// One-line mood description used in prompts.
    var promptDescriptor: String {
        switch self {
        case .sunroom: return "bright bells and glass with open air"
        case .dusk:    return "warm strings and a slow, dusk-coloured tide"
        case .deep:    return "low drones and felt piano, patient and dark"
        case .playful: return "mallets and plucks with quick, light steps"
        }
    }

    var topMIDI: Int { midi(forNormalizedPitch: 1) }
    var bottomMIDI: Int { midi(forNormalizedPitch: 0) }

    /// Maps a normalized vertical position (0 = bottom of the desktop, 1 = top)
    /// to the nearest note in this mood's pentatonic scale.
    func midi(forNormalizedPitch pitch: Double) -> Int {
        let clamped = min(max(pitch, 0), 1)
        let degrees = octaves * intervals.count + 1
        let index = Int((clamped * Double(degrees - 1)).rounded())
        let octave = index / intervals.count
        let degree = index % intervals.count
        return rootMIDI + octave * 12 + intervals[degree]
    }
}

// MARK: - Semantic voice character

enum VoiceCharacter {
    /// Stable FNV-1a hash. Swift's Hasher is seeded per process, which would make
    /// a window change instrument between launches. This must be deterministic.
    static func stableHash(_ string: String) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in string.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }

    static func colorIndex(forApp app: String, bundleIdentifier: String?) -> Int {
        let key = bundleIdentifier ?? app
        return Int(stableHash(key) % 5)
    }

    static func instrument(forApp app: String, bundleIdentifier: String?, mood: Mood) -> Instrument {
        let key = bundleIdentifier ?? app
        let palette = mood.instruments
        let index = Int((stableHash(key) >> 8) % UInt64(palette.count))
        return palette[index]
    }
}
