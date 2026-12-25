import XCTest
@testable import Ensemble

@MainActor
final class AppModelTests: XCTestCase {
    private var originalMood: String?
    private var originalVolume: Any?
    private var originalPlaying: Any?

    override func setUp() async throws {
        let defaults = UserDefaults.standard
        originalMood = defaults.string(forKey: "ensemble.mood")
        originalVolume = defaults.object(forKey: "ensemble.volume")
        originalPlaying = defaults.object(forKey: "ensemble.isPlaying")
        defaults.removeObject(forKey: "ensemble.mood")
        defaults.removeObject(forKey: "ensemble.volume")
        defaults.removeObject(forKey: "ensemble.isPlaying")
    }

    override func tearDown() async throws {
        let defaults = UserDefaults.standard
        if let originalMood { defaults.set(originalMood, forKey: "ensemble.mood") } else { defaults.removeObject(forKey: "ensemble.mood") }
        if let originalVolume { defaults.set(originalVolume, forKey: "ensemble.volume") } else { defaults.removeObject(forKey: "ensemble.volume") }
        if let originalPlaying { defaults.set(originalPlaying, forKey: "ensemble.isPlaying") } else { defaults.removeObject(forKey: "ensemble.isPlaying") }
    }

    func testDefaults() {
        let model = AppModel()
        XCTAssertEqual(model.mood, .sunroom)
        XCTAssertEqual(model.volume, 0.62, accuracy: 0.0001)
        XCTAssertTrue(model.isPlaying)
        XCTAssertTrue(model.voices.isEmpty)
        XCTAssertEqual(model.pieceTitle, "Sunroom quiet")
        XCTAssertEqual(model.noteSource, .fieldNote)
        XCTAssertFalse(model.canHold)
    }

    func testMoodChangeRevoicesEmptyStateAndPersists() {
        let model = AppModel()
        model.setMood(.dusk)
        XCTAssertEqual(model.mood, .dusk)
        XCTAssertEqual(model.pieceTitle, "Dusk quiet")
        XCTAssertEqual(model.programNote, "A quiet room in A minor pentatonic, waiting for a window.")
        XCTAssertEqual(UserDefaults.standard.string(forKey: "ensemble.mood"), "dusk")
    }

    func testHoldWithoutVoicesDoesNothing() {
        let model = AppModel()
        model.setHeld(true)
        XCTAssertFalse(model.isHeld)
        XCTAssertTrue(model.voices.isEmpty)
    }

    func testSelectionWithoutVoicesIsSafe() {
        let model = AppModel()
        model.selectVoice(123)
        XCTAssertNil(model.selectedVoiceID)
        model.toggleSolo()
        XCTAssertNil(model.soloedVoiceID)
        model.clearSelection()
        XCTAssertNil(model.selectedVoiceID)
    }

    func testVolumeClampsAndPersists() {
        let model = AppModel()
        model.setVolume(2.5)
        XCTAssertEqual(model.volume, 1.0)
        model.setVolume(-1)
        XCTAssertEqual(model.volume, 0.0)
        XCTAssertEqual(UserDefaults.standard.double(forKey: "ensemble.volume"), 0.0)
    }

    func testPlaybackStatePersists() {
        let model = AppModel()
        model.setPlaying(false)
        XCTAssertFalse(model.isPlaying)
        XCTAssertEqual(UserDefaults.standard.object(forKey: "ensemble.isPlaying") as? Bool, false)
    }

    func testRegenerateNoteOnEmptyStateUsesFieldNote() {
        let model = AppModel()
        model.regenerateNote()
        XCTAssertEqual(model.noteSource, .fieldNote)
        XCTAssertEqual(model.pieceTitle, "Sunroom quiet")
        XCTAssertFalse(model.isGeneratingNote)
    }
}
