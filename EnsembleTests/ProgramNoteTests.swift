import XCTest
@testable import Ensemble

final class ProgramNoteTests: XCTestCase {
    func testVoiceWordSequence() {
        XCTAssertEqual(ProgramNoteService.voiceWord(for: 0), "quiet")
        XCTAssertEqual(ProgramNoteService.voiceWord(for: 1), "solo")
        XCTAssertEqual(ProgramNoteService.voiceWord(for: 2), "duet")
        XCTAssertEqual(ProgramNoteService.voiceWord(for: 3), "trio")
        XCTAssertEqual(ProgramNoteService.voiceWord(for: 4), "quartet")
        XCTAssertEqual(ProgramNoteService.voiceWord(for: 5), "quintet")
        XCTAssertEqual(ProgramNoteService.voiceWord(for: 8), "octet")
        XCTAssertEqual(ProgramNoteService.voiceWord(for: 9), "ensemble")
    }

    func testArticle() {
        XCTAssertEqual(ProgramNoteService.article(for: "solo"), "A")
        XCTAssertEqual(ProgramNoteService.article(for: "octet"), "An")
        XCTAssertEqual(ProgramNoteService.article(for: "ensemble"), "An")
    }

    func testEnglishList() {
        XCTAssertEqual(ProgramNoteService.englishList([]), "no open windows")
        XCTAssertEqual(ProgramNoteService.englishList(["Safari"]), "Safari")
        XCTAssertEqual(ProgramNoteService.englishList(["Safari", "Notes"]), "Safari and Notes")
        XCTAssertEqual(ProgramNoteService.englishList(["Safari", "Notes", "Music"]), "Safari, Notes, and Music")
    }

    func testUniqueNames() {
        let names = ["Safari", "safari", "  Notes  ", "", "Notes", "Music"]
        XCTAssertEqual(ProgramNoteService.uniqueNames(names), ["Safari", "Notes", "Music"])
    }

    func testFallbackQuartetNote() {
        let note = ProgramNoteService.fallback(
            mood: .sunroom,
            appNames: ["Xcode", "Safari", "Notes", "Music"],
            voiceCount: 4
        )
        XCTAssertEqual(note.title, "Sunroom quartet")
        XCTAssertEqual(note.note, "A quartet in D major pentatonic for Xcode, Safari, Notes, and Music.")
        XCTAssertEqual(note.source, .fieldNote)
    }

    func testFallbackOctetArticle() {
        let apps = (1...8).map { "App\($0)" }
        let note = ProgramNoteService.fallback(mood: .deep, appNames: apps, voiceCount: 8)
        XCTAssertEqual(note.title, "Deep octet")
        XCTAssertTrue(note.note.hasPrefix("An octet in G minor pentatonic for "))
        XCTAssertTrue(note.note.hasSuffix("App8."))
    }

    func testFallbackEmpty() {
        let note = ProgramNoteService.fallback(mood: .dusk, appNames: [], voiceCount: 0)
        XCTAssertEqual(note.title, "Dusk quiet")
        XCTAssertEqual(note.note, "A quiet room in A minor pentatonic, waiting for a window.")
        XCTAssertEqual(note.source, .fieldNote)
    }

    func testFallbackSolo() {
        let note = ProgramNoteService.fallback(mood: .playful, appNames: ["Safari"], voiceCount: 1)
        XCTAssertEqual(note.title, "Playful solo")
        XCTAssertEqual(note.note, "A solo in G major pentatonic for Safari.")
    }

    func testCleanTitle() {
        XCTAssertEqual(ProgramNoteService.cleanTitle("  \"Sunroom Resonance\"\n"), "Sunroom Resonance")
        XCTAssertEqual(ProgramNoteService.cleanTitle("one two three four five six seven eight"), "one two three four five six")
        let long = String(repeating: "a", count: 80)
        XCTAssertLessThanOrEqual(ProgramNoteService.cleanTitle(long).count, 54)
    }

    func testCleanNote() {
        XCTAssertEqual(ProgramNoteService.cleanNote("  \"Bright bells.\"  "), "Bright bells.")
        XCTAssertEqual(ProgramNoteService.cleanNote("line one\nline two"), "line one line two")
        XCTAssertEqual(ProgramNoteService.cleanNote("a  b"), "a b")
        let long = String(repeating: "word ", count: 80)
        let cleaned = ProgramNoteService.cleanNote(long)
        XCTAssertLessThanOrEqual(cleaned.count, 220)
        XCTAssertTrue(cleaned.hasSuffix("…"))
    }

    func testPromptIncludesMoodAndApps() {
        let prompt = ProgramNoteService.prompt(mood: .dusk, appNames: ["Safari", "Notes"], voiceCount: 3)
        XCTAssertTrue(prompt.contains("Safari, Notes"))
        XCTAssertTrue(prompt.contains("3 voices"))
        XCTAssertTrue(prompt.contains("Dusk"))
        XCTAssertTrue(prompt.contains("A minor pentatonic"))
    }
}
