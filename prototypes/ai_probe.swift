import Foundation
import NaturalLanguage
#if canImport(FoundationModels)
import FoundationModels
#endif

let embedding = NLEmbedding.wordEmbedding(for: .english)
print("embedding available:", embedding != nil)
if let e = embedding {
    let words = ["code", "terminal", "browser", "mail", "music", "photo", "chat", "spreadsheet", "note", "design"]
    let seeds = ["bell", "glass", "piano", "strings", "bass", "flute", "mallet", "harp", "reed", "brass"]
    for w in words {
        var best: (String, Double)? = nil
        for s in seeds {
            let d = e.distance(between: w, and: s, distanceType: .cosine)
            if best == nil || d < best!.1 { best = (s, d) }
        }
        print(w, "->", best?.0 ?? "?", best.map { String(format: "%.3f", $0.1) } ?? "")
    }
}
#if canImport(FoundationModels)
if #available(macOS 26.0, *) {
    let model = SystemLanguageModel.default
    print("FM availability:", model.availability)
    switch model.availability {
    case .available:
        Task {
            do {
                let session = LanguageModelSession(instructions: "You are a concise music critic. Write one sentence.")
                let response = try await session.respond(to: "Write a one-sentence program note for a D-major ambient piece inspired by open windows named Xcode, Safari, Notes, and Music.")
                print("FM RESPONSE:", response.content)
            } catch {
                print("FM ERROR:", error)
            }
            exit(0)
        }
        RunLoop.main.run(until: Date().addingTimeInterval(20))
    case .unavailable(let reason):
        print("FM unavailable reason:", reason)
    @unknown default:
        print("FM unknown")
    }
}
#endif
