import Foundation
import SwiftData

/// A fictional character the writer is building. Everything the writer knows (or has decided)
/// about them — the spine the interview system prompt is assembled from. Owns its interview
/// turns and any fragments filed from it.
@Model
final class CharacterSheet {
    @Attribute(.unique) var id: UUID
    /// The character's name.
    var name: String
    /// A one-line concept: "Un curé défroqué qui répare des montres."
    var concept: String
    /// Free-text age ("la cinquantaine", "27", "vieux comme le monde").
    var age: String
    /// The WANT — what they pursue.
    var want: String
    /// The WOUND — what hurt them.
    var wound: String
    /// Voice / diction notes — how they talk.
    var voiceNotes: String
    /// Free-form traits, one per line.
    var traits: String
    var createdAt: Date

    /// The interview transcript, oldest first.
    @Relationship(deleteRule: .cascade, inverse: \InterviewTurn.character)
    var turns: [InterviewTurn]

    /// Fragments filed into le tiroir from this character.
    @Relationship(deleteRule: .nullify, inverse: \Fragment.character)
    var fragments: [Fragment]

    init(name: String,
         concept: String = "",
         age: String = "",
         want: String = "",
         wound: String = "",
         voiceNotes: String = "",
         traits: String = "",
         createdAt: Date = .now) {
        self.id = UUID()
        self.name = name
        self.concept = concept
        self.age = age
        self.want = want
        self.wound = wound
        self.voiceNotes = voiceNotes
        self.traits = traits
        self.createdAt = createdAt
        self.turns = []
        self.fragments = []
    }

    /// A display-safe name that never renders empty.
    var displayName: String {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return n.isEmpty ? (AppLang.current == .fr ? "Sans nom" : "Unnamed") : n
    }

    /// Turns sorted oldest → newest for the chat view.
    var orderedTurns: [InterviewTurn] {
        turns.sorted { $0.createdAt < $1.createdAt }
    }
}
