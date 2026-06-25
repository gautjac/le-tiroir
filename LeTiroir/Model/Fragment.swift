import Foundation
import SwiftData

/// A character fragment filed into le tiroir — the writer's raw material. A quotable scrap of
/// the character (a reply, or any passage the writer selected), stamped with one tag, an
/// optional "why" the AI suggested, and an optional personal note. The card-catalog card.
@Model
final class Fragment {
    @Attribute(.unique) var id: UUID
    /// The quoted text — the fragment itself.
    var text: String
    /// The filing tag's stable raw value (a `FragmentTag.rawValue`).
    var tagRaw: String
    /// A short label the AI suggested for *why* this fragment matters ("Il évite de nommer
    /// sa mère"). Editable; may be empty.
    var why: String
    /// The writer's own note. May be empty.
    var note: String
    var filedAt: Date

    var character: CharacterSheet?

    init(text: String,
         tag: FragmentTag,
         why: String = "",
         note: String = "",
         filedAt: Date = .now) {
        self.id = UUID()
        self.text = text
        self.tagRaw = tag.rawValue
        self.why = why
        self.note = note
        self.filedAt = filedAt
    }

    /// The filing tag, defaulting to `.voix` if a stored raw value ever fails to parse
    /// (forward-compatible: a fragment is never lost, it just lands in the most generic tab).
    var tag: FragmentTag {
        get { FragmentTag.parse(tagRaw) ?? .voix }
        set { tagRaw = newValue.rawValue }
    }

    /// A compact, copy-ready rendering of the card for the share sheet / clipboard.
    func quotable(characterName: String) -> String {
        var lines = ["« \(text) »", "— \(characterName)"]
        let stampLabel = tag.label
        if !why.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("[\(stampLabel)] \(why)")
        } else {
            lines.append("[\(stampLabel)]")
        }
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNote.isEmpty { lines.append(trimmedNote) }
        return lines.joined(separator: "\n")
    }
}
