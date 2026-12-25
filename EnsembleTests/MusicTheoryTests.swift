import XCTest
@testable import Ensemble

final class MusicTheoryTests: XCTestCase {
    func testNoteNames() {
        XCTAssertEqual(MusicTheory.noteName(forMIDI: 60), "C4")
        XCTAssertEqual(MusicTheory.noteName(forMIDI: 61), "C♯4")
        XCTAssertEqual(MusicTheory.noteName(forMIDI: 69), "A4")
        XCTAssertEqual(MusicTheory.noteName(forMIDI: 50), "D3")
        XCTAssertEqual(MusicTheory.noteName(forMIDI: 86), "D6")
    }

    func testFrequencies() {
        XCTAssertEqual(MusicTheory.frequency(forMIDI: 69), 440, accuracy: 0.0001)
        XCTAssertEqual(MusicTheory.frequency(forMIDI: 81), 880, accuracy: 0.0001)
        XCTAssertEqual(MusicTheory.frequency(forMIDI: 57), 220, accuracy: 0.0001)
    }

    func testEveryMoodIsPentatonicAndMonotonic() {
        for mood in Mood.allCases {
            XCTAssertEqual(mood.intervals.count, 5, "\(mood) must have five scale degrees")
            XCTAssertEqual(mood.octaves, 3, "\(mood) should span three octaves")
            XCTAssertEqual(mood.midi(forNormalizedPitch: 0), mood.rootMIDI)
            XCTAssertEqual(mood.midi(forNormalizedPitch: 1), mood.rootMIDI + 36)

            var last = Int.min
            for step in 0...100 {
                let midi = mood.midi(forNormalizedPitch: Double(step) / 100)
                XCTAssertGreaterThanOrEqual(midi, last, "\(mood) must not descend as windows rise")
                XCTAssertGreaterThanOrEqual(midi, 0)
                XCTAssertLessThanOrEqual(midi, 127)
                let pitchClass = midi % 12
                let allowed = mood.intervals.map { (mood.rootMIDI + $0) % 12 }
                XCTAssertTrue(allowed.contains(pitchClass), "\(mood) produced \(MusicTheory.noteName(forMIDI: midi)) outside its scale")
                last = midi
            }
        }
    }

    func testPitchMappingClampsOutOfRangeInput() {
        for mood in Mood.allCases {
            XCTAssertEqual(mood.midi(forNormalizedPitch: -3), mood.midi(forNormalizedPitch: 0))
            XCTAssertEqual(mood.midi(forNormalizedPitch: 4), mood.midi(forNormalizedPitch: 1))
        }
    }

    func testPitchMappingExample() {
        // Top 10% of a Sunroom desktop is B5 under three octaves of D major pentatonic.
        XCTAssertEqual(Mood.sunroom.midi(forNormalizedPitch: 0.9), 83)
        XCTAssertEqual(MusicTheory.noteName(forMIDI: 83), "B5")
    }

    func testInstrumentsAreFromMoodPalette() {
        for mood in Mood.allCases {
            for app in ["Safari", "Xcode", "Notes", "Terminal", "Music", "Finder"] {
                let instrument = VoiceCharacter.instrument(forApp: app, bundleIdentifier: "com.example.\(app)", mood: mood)
                XCTAssertTrue(mood.instruments.contains(instrument), "\(instrument) is not in \(mood)'s palette")
                XCTAssertTrue(Instrument.allCases.contains(instrument))
            }
        }
    }

    func testVoiceCharacterIsDeterministic() {
        let first = VoiceCharacter.instrument(forApp: "Safari", bundleIdentifier: "com.apple.Safari", mood: .sunroom)
        let second = VoiceCharacter.instrument(forApp: "Safari", bundleIdentifier: "com.apple.Safari", mood: .sunroom)
        XCTAssertEqual(first, second)
        let colorA = VoiceCharacter.colorIndex(forApp: "Safari", bundleIdentifier: "com.apple.Safari")
        let colorB = VoiceCharacter.colorIndex(forApp: "Safari", bundleIdentifier: "com.apple.Safari")
        XCTAssertEqual(colorA, colorB)
        XCTAssertTrue((0..<5).contains(colorA))
    }

    func testVoiceCharacterUsesBundleIdentifierWhenAvailable() {
        let a = VoiceCharacter.colorIndex(forApp: "Renamed", bundleIdentifier: "com.example.same")
        let b = VoiceCharacter.colorIndex(forApp: "Different", bundleIdentifier: "com.example.same")
        XCTAssertEqual(a, b)
    }
}
