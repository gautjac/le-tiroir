import Foundation

/// The card-catalog drawer's index tabs. Every fragment filed into le tiroir wears exactly
/// one of these stamps — the kind of thing the writer reaches for, not a literary genre.
/// FR-first labels (Québécois), each with a short English gloss for accessibility and a
/// catalog symbol for the card's brass stamp.
///
/// This enum is the spine of the filing model and is exercised directly by the unit tests:
/// stable raw values (so stored fragments survive app updates), a lossless round-trip from
/// the model's loose tag strings, and a deterministic display order for the drawer's filter.
enum FragmentTag: String, CaseIterable, Codable, Identifiable, Hashable {
    /// The lie the character tells themselves.
    case mensongeQuIlSeRaconte = "mensonge-qu-il-se-raconte"
    /// The 4am thought — what surfaces when no one is watching.
    case penseeDe4h = "pensee-de-4h"
    /// A tic — a gesture, a verbal habit, a physical thing they do.
    case tic = "tic"
    /// A buried memory.
    case souvenir = "souvenir"
    /// What they want, what they reach for.
    case desir = "desir"
    /// The wound — what hurt them.
    case blessure = "blessure"
    /// A scrap of pure voice — how they actually talk.
    case voix = "voix"

    var id: String { rawValue }

    /// The label stamped on the card, FR-first.
    var label: String {
        switch self {
        case .mensongeQuIlSeRaconte: return AppLang.current == .fr ? "Mensonge qu'il se raconte" : "Lie they tell themselves"
        case .penseeDe4h:            return AppLang.current == .fr ? "Pensée de 4h du matin" : "4am thought"
        case .tic:                   return AppLang.current == .fr ? "Tic" : "Tic"
        case .souvenir:              return AppLang.current == .fr ? "Souvenir" : "Memory"
        case .desir:                 return AppLang.current == .fr ? "Désir" : "Desire"
        case .blessure:              return AppLang.current == .fr ? "Blessure" : "Wound"
        case .voix:                  return AppLang.current == .fr ? "Voix" : "Voice"
        }
    }

    /// A short, language-stable key used in prompts and tests, independent of locale.
    var key: String { rawValue }

    /// SF Symbol stamped on the brass label-holder of each catalog card.
    var symbol: String {
        switch self {
        case .mensongeQuIlSeRaconte: return "theatermasks"
        case .penseeDe4h:            return "moon.stars"
        case .tic:                   return "hand.point.up.left"
        case .souvenir:              return "photo.on.rectangle.angled"
        case .desir:                 return "flame"
        case .blessure:              return "bandage"
        case .voix:                  return "waveform"
        }
    }

    /// The order tabs appear in the drawer's filter strip — wound/want/voice cluster the
    /// "spine" of a character first, then the texture (lie, 4am, memory, tic).
    static var displayOrder: [FragmentTag] {
        [.blessure, .desir, .voix, .mensongeQuIlSeRaconte, .penseeDe4h, .souvenir, .tic]
    }

    /// Lossless, forgiving parse of a tag string coming back from the model or storage.
    /// Accepts the canonical raw value first; falls back to a normalized match (lowercased,
    /// accent/space/underscore-insensitive) so a slightly-off model answer still files
    /// correctly instead of being dropped on the floor. Returns `nil` only when nothing
    /// plausibly matches — the caller then falls back to a sensible default.
    static func parse(_ raw: String) -> FragmentTag? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let exact = FragmentTag(rawValue: trimmed) { return exact }
        let norm = normalize(trimmed)
        return allCases.first { normalize($0.rawValue) == norm }
    }

    /// Strip accents, lowercase, and collapse separators to a single hyphen so that
    /// "Pensée de 4h", "pensee_de_4h", and "pensee-de-4h" all compare equal.
    static func normalize(_ s: String) -> String {
        let folded = s.folding(options: .diacriticInsensitive, locale: .init(identifier: "fr"))
            .lowercased()
        let mapped = folded.map { ch -> Character in
            if ch.isLetter || ch.isNumber { return ch }
            return "-"
        }
        // Collapse runs of hyphens.
        var out = ""
        var lastHyphen = false
        for ch in mapped {
            if ch == "-" {
                if !lastHyphen { out.append(ch) }
                lastHyphen = true
            } else {
                out.append(ch)
                lastHyphen = false
            }
        }
        return out.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }
}
