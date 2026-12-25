import Foundation
#if canImport(FoundationModels)
import FoundationModels
@available(macOS 26.0, *)
@Generable
struct ProgramNote {
    @Guide(description: "A short evocative title, 2 to 5 words, no quotes")
    var title: String
    @Guide(description: "One sentence, at most 24 words, describing the sound")
    var note: String
}
@available(macOS 26.0, *)
func run() async {
    let session = LanguageModelSession(instructions: "You write tiny concert program notes for a generative ambient music app. The music is made from the open windows on a Mac desktop. Be warm, concrete, and never use emoji.")
    do {
        let r = try await session.respond(to: "Open apps: Xcode, Safari, Notes, Music. Mood: Sunroom (D major pentatonic, bright bells and glass). Write a program note.", generating: ProgramNote.self)
        print("TITLE:", r.content.title)
        print("NOTE:", r.content.note)
    } catch { print("ERR", error) }
    exit(0)
}
if #available(macOS 26.0, *) {
    print("avail:", SystemLanguageModel.default.availability)
    Task { await run() }
    RunLoop.main.run(until: Date().addingTimeInterval(30))
}
#endif
