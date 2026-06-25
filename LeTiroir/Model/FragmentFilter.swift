import Foundation

/// Pure, view-agnostic filtering for le tiroir. Kept free of SwiftUI/SwiftData so the drawer's
/// filter behaviour is unit-testable in isolation. Operates on any value matching the small
/// `FragmentLike` shape, so tests can use lightweight stand-ins instead of `@Model` objects.
protocol FragmentLike {
    var tag: FragmentTag { get }
    var characterID: UUID? { get }
    var filedAt: Date { get }
}

extension Fragment: FragmentLike {
    var characterID: UUID? { character?.id }
}

enum FragmentFilter {
    /// Filter a collection of fragments by an optional character and an optional tag, then
    /// return them newest-first (the order the drawer presents). A `nil` selector means
    /// "all" on that axis. Deterministic: ties on `filedAt` are broken by tag display order
    /// so the result is stable across runs.
    static func apply<F: FragmentLike>(
        _ fragments: [F],
        character characterID: UUID?,
        tag: FragmentTag?
    ) -> [F] {
        let order = Dictionary(uniqueKeysWithValues:
            FragmentTag.displayOrder.enumerated().map { ($0.element, $0.offset) })
        return fragments
            .filter { characterID == nil || $0.characterID == characterID }
            .filter { tag == nil || $0.tag == tag }
            .sorted { a, b in
                if a.filedAt != b.filedAt { return a.filedAt > b.filedAt }
                return (order[a.tag] ?? 0) < (order[b.tag] ?? 0)
            }
    }

    /// The set of tags actually present in a collection, in drawer display order — used to
    /// build the filter strip so it only ever offers tabs that have cards behind them.
    static func presentTags<F: FragmentLike>(in fragments: [F]) -> [FragmentTag] {
        let present = Set(fragments.map { $0.tag })
        return FragmentTag.displayOrder.filter { present.contains($0) }
    }

    /// Count of fragments carrying a given tag (after an optional character filter) — for the
    /// little tally next to each filter tab.
    static func count<F: FragmentLike>(
        of tag: FragmentTag,
        in fragments: [F],
        character characterID: UUID?
    ) -> Int {
        fragments
            .filter { characterID == nil || $0.characterID == characterID }
            .filter { $0.tag == tag }
            .count
    }
}
