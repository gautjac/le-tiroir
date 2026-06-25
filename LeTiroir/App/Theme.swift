import SwiftUI

/// Le Tiroir's visual identity: a writer's wooden card-catalog. Warm walnut grounds and
/// brass fittings, index-card cream for the cards, a serif/typewriter accent for the
/// character's *speech* against a clean sans for the chrome. The whole app feels like
/// pulling a drawer of fiches in a quiet archive.
enum Theme {
    // MARK: Palette

    /// The cabinet's deep walnut ground — warm, almost black, never cold.
    static let walnut = Color(red: 0.157, green: 0.114, blue: 0.082)      // #281D15
    /// A raised walnut surface — a drawer face, a panel.
    static let walnutLight = Color(red: 0.227, green: 0.165, blue: 0.118) // #3A2A1E
    /// Index-card cream — the fiche paper.
    static let card = Color(red: 0.961, green: 0.937, blue: 0.882)        // #F5EFE1
    /// A slightly warmer cream for ruled lines / secondary card areas.
    static let cardSoft = Color(red: 0.910, green: 0.878, blue: 0.804)    // #E8E0CD
    /// Ink on the card — a soft sepia-black, like an old typewriter ribbon.
    static let ink = Color(red: 0.176, green: 0.149, blue: 0.118)         // #2D261E
    /// Muted ink for secondary text on cream.
    static let inkDim = Color(red: 0.176, green: 0.149, blue: 0.118).opacity(0.58)
    /// Cream-on-walnut text for the chrome.
    static let cream = Color(red: 0.957, green: 0.929, blue: 0.871)       // #F4EDDE
    /// Muted cream for secondary chrome text.
    static let creamDim = Color(red: 0.957, green: 0.929, blue: 0.871).opacity(0.60)
    /// Brass — the drawer pulls, the label-holders, the accent of recognition.
    static let brass = Color(red: 0.776, green: 0.612, blue: 0.310)       // #C69C4F
    /// A deeper, antiqued brass for borders and pressed states.
    static let brassDeep = Color(red: 0.557, green: 0.420, blue: 0.196)   // #8E6B32
    /// The red filing-thread / "kept" accent.
    static let thread = Color(red: 0.690, green: 0.302, blue: 0.255)      // #B04D41
    /// Faint hairline for borders on walnut.
    static let hair = Color(red: 0.957, green: 0.929, blue: 0.871).opacity(0.12)

    /// Walnut grain gradient behind the whole app — a cabinet lit from above.
    static let woodGradient = LinearGradient(
        colors: [
            Color(red: 0.196, green: 0.141, blue: 0.098),   // lit walnut
            Color(red: 0.157, green: 0.114, blue: 0.082),   // walnut
            Color(red: 0.110, green: 0.078, blue: 0.055),   // shadowed base
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    // MARK: Type

    /// Serif display — the brass-label voice: app name, screen titles, character names.
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Typewriter / monospaced-serif accent — the character's *spoken* lines on a card,
    /// like a transcript struck on paper.
    static func typed(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Clean sans body — chrome, labels, controls.
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    // MARK: Metrics

    static let corner: CGFloat = 18
    static let cardCorner: CGFloat = 6   // index cards have barely-rounded corners
}

/// A walnut panel surface for the chrome (drawer faces, sections).
struct PanelSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .fill(Theme.walnutLight)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .strokeBorder(Theme.hair, lineWidth: 1)
            )
    }
}

/// An index-card surface: cream paper, a faint ruled top edge, soft drop shadow.
struct IndexCardSurface: ViewModifier {
    var elevated: Bool = true
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cardCorner, style: .continuous)
                    .strokeBorder(Theme.brassDeep.opacity(0.18), lineWidth: 1)
            )
            .shadow(color: .black.opacity(elevated ? 0.35 : 0), radius: elevated ? 10 : 0, x: 0, y: elevated ? 5 : 0)
    }
}

extension View {
    func panelSurface() -> some View { modifier(PanelSurface()) }
    func indexCard(elevated: Bool = true) -> some View { modifier(IndexCardSurface(elevated: elevated)) }
}

// MARK: - Button styles (shared across views)

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.walnut)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.brass)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.cream)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.brass.opacity(0.5), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
