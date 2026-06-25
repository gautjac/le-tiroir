import SwiftUI

/// The brass label-holder stamp that rides on every catalog card and filter tab. A small
/// rounded brass plate with the tag's symbol and label — the drawer's index tab.
struct TagStamp: View {
    let tag: FragmentTag
    var compact: Bool = false
    var selected: Bool = true

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: tag.symbol)
                .font(.system(size: compact ? 10 : 11, weight: .semibold))
            Text(tag.label)
                .font(Theme.body(compact ? 11 : 12, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(selected ? Theme.walnut : Theme.brass)
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 4 : 5)
        .background(
            Capsule(style: .continuous)
                .fill(selected ? Theme.brass : Color.clear)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Theme.brass.opacity(selected ? 0 : 0.55), lineWidth: 1)
        )
    }
}
