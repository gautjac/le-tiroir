import Foundation
import SwiftData

/// One line of the interview transcript — either the writer's question or the character's
/// reply (in voice). Persisted so the conversation survives relaunch and so a reply can be
/// long-pressed and filed into le tiroir.
@Model
final class InterviewTurn {
    @Attribute(.unique) var id: UUID
    /// Who is speaking.
    var roleRaw: String
    /// The text of the turn.
    var text: String
    var createdAt: Date
    /// `true` when this is a "Provoque-le" self-revelation rather than an answer to the
    /// writer's own question — rendered with the 4am-question header.
    var isProvocation: Bool
    /// For a provocation turn, the sharp question Claude posed before answering it.
    var provocationQuestion: String?

    var character: CharacterSheet?

    init(role: Role,
         text: String,
         createdAt: Date = .now,
         isProvocation: Bool = false,
         provocationQuestion: String? = nil) {
        self.id = UUID()
        self.roleRaw = role.rawValue
        self.text = text
        self.createdAt = createdAt
        self.isProvocation = isProvocation
        self.provocationQuestion = provocationQuestion
    }

    enum Role: String {
        /// The writer asking.
        case writer
        /// The character answering, in voice.
        case character
    }

    var role: Role { Role(rawValue: roleRaw) ?? .character }
}
