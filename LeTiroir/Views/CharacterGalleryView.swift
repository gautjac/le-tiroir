import SwiftUI
import SwiftData

/// Personnages — the gallery of character cards, each an index card with name, concept, and
/// a count of fragments filed. Tap to interview; "+" to create. Edit/delete via swipe.
struct CharacterGalleryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \CharacterSheet.createdAt, order: .reverse) private var characters: [CharacterSheet]

    @State private var editing: CharacterSheet?
    @State private var creatingNew = false

    private let columns = [GridItem(.adaptive(minimum: 158), spacing: 14)]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.woodGradient.ignoresSafeArea()
                content
            }
            .navigationTitle("Personnages")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        creatingNew = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .tint(Theme.brass)
                    .accessibilityLabel("Nouveau personnage")
                }
            }
            .sheet(isPresented: $creatingNew) {
                CharacterEditorView(character: nil)
            }
            .sheet(item: $editing) { sheet in
                CharacterEditorView(character: sheet)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if characters.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(characters) { character in
                        NavigationLink {
                            InterviewView(character: character)
                        } label: {
                            CharacterCard(character: character)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button {
                                editing = character
                            } label: { Label("Modifier la fiche", systemImage: "pencil") }
                            Button(role: .destructive) {
                                delete(character)
                            } label: { Label("Supprimer", systemImage: "trash") }
                        }
                    }
                }
                .padding(16)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Image(systemName: "person.crop.rectangle.stack")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(Theme.brass)
            Text("Le tiroir est vide.")
                .font(Theme.display(24, weight: .semibold))
                .foregroundStyle(Theme.cream)
            Text("Crée un personnage, puis interroge-le. Tu vas arrêter d'écrire ses répliques et te mettre à l'écouter.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.creamDim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 36)
            Button {
                creatingNew = true
            } label: {
                Text("Créer un personnage")
                    .font(Theme.body(15, weight: .semibold))
                    .padding(.horizontal, 22).padding(.vertical, 12)
            }
            .buttonStyle(PrimaryButton())
        }
        .padding(.bottom, 40)
    }

    private func delete(_ character: CharacterSheet) {
        context.delete(character)
        try? context.save()
    }
}

/// One character index card in the gallery.
private struct CharacterCard: View {
    let character: CharacterSheet

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // The ruled header band, like a fiche's title rule.
            VStack(alignment: .leading, spacing: 4) {
                Text(character.displayName)
                    .font(Theme.display(19, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                if !character.concept.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(character.concept)
                        .font(Theme.body(12))
                        .foregroundStyle(Theme.inkDim)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 14)

            Rectangle()
                .fill(Theme.brassDeep.opacity(0.22))
                .frame(height: 1)
                .padding(.bottom, 8)

            HStack(spacing: 6) {
                Image(systemName: "tray.full")
                    .font(.system(size: 11))
                Text(fragmentTally)
                    .font(Theme.body(11, weight: .medium))
                Spacer()
                Image(systemName: "bubble.left.and.bubble.right")
                    .font(.system(size: 11))
                Text("\(character.turns.count)")
                    .font(Theme.body(11, weight: .medium))
            }
            .foregroundStyle(Theme.inkDim)
        }
        .padding(14)
        .frame(height: 158, alignment: .top)
        .indexCard()
    }

    private var fragmentTally: String {
        let n = character.fragments.count
        if n == 0 { return "Aucun fragment" }
        return n == 1 ? "1 fragment" : "\(n) fragments"
    }
}
