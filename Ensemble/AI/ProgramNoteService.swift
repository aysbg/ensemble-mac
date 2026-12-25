import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

enum NoteSource: String, Sendable {
    case foundationModel
    case fieldNote

    var badge: String {
        switch self {
        case .foundationModel: return "ON-DEVICE"
        case .fieldNote: return "FIELD NOTE"
        }
    }
}

struct ProgramNote: Equatable, Sendable {
    var title: String
    var note: String
    var source: NoteSource
}

#if canImport(FoundationModels)
@available(macOS 26.0, *)
@Generable
private struct GeneratedProgramNote {
    @Guide(description: "A short, evocative title for this piece, 2 to 5 words. No quotes. Do not use the word Ensemble.")
    var title: String

    @Guide(description: "One warm, concrete sentence of at most 24 words, like a concert program note. No emoji, no hype, no mention of AI.")
    var note: String
}
#endif

/// Writes a tiny concert program note for the current desktop. Uses Apple's
/// on-device foundation model when macOS 26+ and Apple Intelligence are
/// available; otherwise returns an honest deterministic field note.
struct ProgramNoteService {
    static func isFoundationModelAvailable() -> Bool {
        if ProcessInfo.processInfo.environment["ENSEMBLE_DISABLE_AI"] == "1" {
            return false
        }
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability {
                return true
            }
        }
        #endif
        return false
    }

    func generate(mood: Mood, appNames: [String], voiceCount: Int) async -> ProgramNote {
        let apps = Self.uniqueNames(appNames)
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability {
                let prompt = Self.prompt(mood: mood, appNames: apps, voiceCount: voiceCount)
                let session = LanguageModelSession(instructions: Self.instructions)
                do {
                    let response = try await session.respond(to: prompt, generating: GeneratedProgramNote.self)
                    let title = Self.cleanTitle(response.content.title)
                    let note = Self.cleanNote(response.content.note)
                    if !title.isEmpty, !note.isEmpty {
                        return ProgramNote(title: title, note: note, source: .foundationModel)
                    }
                } catch {
                    // Fall through to the field note. The music never depends on this.
                }
            }
        }
        #endif
        return Self.fallback(mood: mood, appNames: apps, voiceCount: voiceCount)
    }

    // MARK: Prompt

    static let instructions = """
    You write the tiny program notes printed in a concert hall for a generative ambient music app. \
    The music is made live from the open windows on a Mac desktop: each window is a voice, higher on screen is higher in pitch, left and right is stereo place, and a larger window has more body. \
    Write a short, evocative title (2 to 5 words) and one sentence (at most 24 words) that feels like a real program note. Be warm, concrete, and calm. \
    You may mention one or two of the open apps, but do not list all of them mechanically. \
    Never mention AI, models, generation, prompts, or that you are an assistant. Never use emoji. Do not wrap the title in quotes.
    """

    static func prompt(mood: Mood, appNames: [String], voiceCount: Int) -> String {
        let list = appNames.isEmpty ? "none yet" : appNames.joined(separator: ", ")
        let count = voiceCount == 1 ? "1 voice" : "\(voiceCount) voices"
        return """
        Open apps: \(list).
        Voice count: \(count).
        Mood: \(mood.title) — \(mood.scaleName), \(mood.promptDescriptor).
        Write the program note for this live piece.
        """
    }

    // MARK: Cleaning

    static func cleanTitle(_ raw: String) -> String {
        var title = raw
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        title = title.trimmingCharacters(in: CharacterSet(charactersIn: "\"'“”‘’"))
        let words = title.split(whereSeparator: { $0 == " " || $0 == "\t" }).prefix(6)
        title = words.joined(separator: " ")
        if title.count > 54 {
            title = String(title.prefix(54)).trimmingCharacters(in: .whitespaces)
        }
        return title
    }

    static func cleanNote(_ raw: String) -> String {
        var note = raw
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        note = note.trimmingCharacters(in: CharacterSet(charactersIn: "\"'“”‘’"))
        if note.count > 220 {
            note = String(note.prefix(217)).trimmingCharacters(in: .whitespaces) + "…"
        }
        return note
    }

    // MARK: Fallback

    static func fallback(mood: Mood, appNames: [String], voiceCount: Int) -> ProgramNote {
        let apps = uniqueNames(appNames)
        let word = voiceWord(for: voiceCount)
        let title = "\(mood.title) \(word)"
        let note: String
        if apps.isEmpty {
            note = "A quiet room in \(mood.scaleName), waiting for a window."
        } else {
            note = "\(article(for: word)) \(word) in \(mood.scaleName) for \(englishList(apps))."
        }
        return ProgramNote(title: title, note: note, source: .fieldNote)
    }

    static func uniqueNames(_ names: [String]) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for name in names {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let key = trimmed.lowercased()
            if seen.insert(key).inserted {
                out.append(String(trimmed.prefix(28)))
            }
        }
        return out
    }

    static func voiceWord(for count: Int) -> String {
        switch count {
        case 0: return "quiet"
        case 1: return "solo"
        case 2: return "duet"
        case 3: return "trio"
        case 4: return "quartet"
        case 5: return "quintet"
        case 6: return "sextet"
        case 7: return "septet"
        case 8: return "octet"
        default: return "ensemble"
        }
    }

    static func article(for word: String) -> String {
        guard let first = word.lowercased().first else { return "A" }
        return "aeiou".contains(first) ? "An" : "A"
    }

    static func englishList(_ items: [String]) -> String {
        switch items.count {
        case 0: return "no open windows"
        case 1: return items[0]
        case 2: return "\(items[0]) and \(items[1])"
        default:
            let head = items.dropLast().joined(separator: ", ")
            return "\(head), and \(items.last ?? "")"
        }
    }
}
