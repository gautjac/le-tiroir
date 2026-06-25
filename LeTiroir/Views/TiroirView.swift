import SwiftUI
import SwiftData

/// Le Tiroir — the payoff. A browsable card-catalog of every fragment, filterable by
/// character and by tag. Each card is a quotable fiche with a brass tag stamp; tap to
/// copy or share. The writer's raw-material drawer.
struct TiroirView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Fragment.filedAt, order: .reverse) private var fragments: [Fragment]
    @Query(sort: \CharacterSheet.createdAt) private var characters: [CharacterSheet]

    @State private var characterFilter: UUID?
    @State private var tagFilter: FragmentTag?
    @State private var editing: Fragment?

    private let columns = [GridItem(.adaptive(minimum: 240), spacing: 14)]

    private var visible: [Fragment] {
        FragmentFilter.apply(fragments, character: characterFilter, tag: tagFilter)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.woodGradient.ignoresSafeArea()
                if fragments.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 0) {
                        filterStrip
                        cards
                    }
                }
            }
            .navigationTitle("Le Tiroir")
            .sheet(item: $editing) { fragment in
                FragmentEditSheet(fragment: fragment)
            }
        }
    }

    // MARK: Filters

    private var filterStrip: some View {
        VStack(spacing: 8) {
            // Character filter
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(label: "Tous", active: characterFilter == nil) { characterFilter = nil }
                    ForEach(characters) { c in
                        chip(label: c.displayName, active: characterFilter == c.id) {
                            characterFilter = (characterFilter == c.id) ? nil : c.id
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            // Tag filter — only tags that actually have cards (after the character filter).
            let scoped = FragmentFilter.apply(fragments, character: characterFilter, tag: nil)
            let present = FragmentFilter.presentTags(in: scoped)
            if !present.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button { tagFilter = nil } label: {
                            tagChipLabel(text: "Tout", count: scoped.count, active: tagFilter == nil)
                        }.buttonStyle(.plain)
                        ForEach(present) { tag in
                            Button {
                                tagFilter = (tagFilter == tag) ? nil : tag
                            } label: {
                                HStack(spacing: 4) {
                                    TagStamp(tag: tag, compact: true, selected: tagFilter == tag)
                                    Text("\(FragmentFilter.count(of: tag, in: fragments, character: characterFilter))")
                                        .font(Theme.body(11, weight: .semibold))
                                        .foregroundStyle(Theme.creamDim)
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
        .padding(.vertical, 10)
        .background(Theme.walnut.opacity(0.4))
    }

    private func chip(label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(Theme.body(13, weight: .semibold))
                .foregroundStyle(active ? Theme.walnut : Theme.cream)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Capsule().fill(active ? Theme.brass : Theme.walnutLight))
                .overlay(Capsule().strokeBorder(Theme.hair, lineWidth: active ? 0 : 1))
        }
        .buttonStyle(.plain)
    }

    private func tagChipLabel(text: String, count: Int, active: Bool) -> some View {
        HStack(spacing: 4) {
            Text(text)
                .font(Theme.body(12, weight: .semibold))
                .foregroundStyle(active ? Theme.walnut : Theme.cream)
            Text("\(count)")
                .font(Theme.body(11, weight: .semibold))
                .foregroundStyle(active ? Theme.walnut.opacity(0.7) : Theme.creamDim)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(active ? Theme.brass : Theme.walnutLight))
        .overlay(Capsule().strokeBorder(Theme.hair, lineWidth: active ? 0 : 1))
    }

    // MARK: Cards

    private var cards: some View {
        ScrollView {
            if visible.isEmpty {
                Text("Aucun fragment sous ce filtre.")
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.creamDim)
                    .padding(.top, 50)
            } else {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(visible) { fragment in
                        FragmentCard(fragment: fragment,
                                     characterName: fragment.character?.displayName ?? "—")
                            .onTapGesture { editing = fragment }
                            .contextMenu {
                                Button {
                                    UIPasteboard.general.string = fragment.quotable(characterName: fragment.character?.displayName ?? "—")
                                } label: { Label("Copier la fiche", systemImage: "doc.on.doc") }
                                Button { editing = fragment } label: {
                                    Label("Modifier", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    context.delete(fragment)
                                    try? context.save()
                                } label: { Label("Retirer du tiroir", systemImage: "trash") }
                            }
                    }
                }
                .padding(16)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 50, weight: .light))
                .foregroundStyle(Theme.brass)
            Text("Le tiroir est encore vide.")
                .font(Theme.display(22, weight: .semibold))
                .foregroundStyle(Theme.cream)
            Text("Interroge un personnage, puis garde ses meilleures réponses. Elles s'empileront ici, classées, prêtes à servir.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.creamDim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 40)
        }
    }
}

/// One catalog card in the drawer.
struct FragmentCard: View {
    let fragment: Fragment
    let characterName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TagStamp(tag: fragment.tag, compact: true)
                Spacer()
                ShareLink(item: fragment.quotable(characterName: characterName)) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.brassDeep)
                }
            }
            Text("« \(fragment.text) »")
                .font(Theme.typed(16))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)

            if !fragment.why.isEmpty {
                Text(fragment.why)
                    .font(Theme.body(12).italic())
                    .foregroundStyle(Theme.inkDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !fragment.note.isEmpty {
                HStack(alignment: .top, spacing: 5) {
                    Image(systemName: "pencil.line").font(.system(size: 10)).foregroundStyle(Theme.thread)
                    Text(fragment.note)
                        .font(Theme.body(12))
                        .foregroundStyle(Theme.inkDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Rectangle().fill(Theme.brassDeep.opacity(0.18)).frame(height: 1)
            HStack {
                Text(characterName)
                    .font(Theme.body(11, weight: .semibold))
                    .foregroundStyle(Theme.inkDim)
                Spacer()
                Text(fragment.filedAt.formatted(date: .abbreviated, time: .omitted))
                    .font(Theme.body(10))
                    .foregroundStyle(Theme.inkDim.opacity(0.8))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .indexCard()
    }
}
