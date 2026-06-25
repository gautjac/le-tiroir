import SwiftUI
import SwiftData

/// Garder dans le tiroir — the filing sheet. Shows the quoted fragment, asks Opus to suggest
/// a tag + a "why" (forced tool_use), lets the writer override the tag and add a personal
/// note, then files it as a `Fragment`.
struct FileFragmentSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let character: CharacterSheet
    /// The full text the writer tapped to file. The writer can trim it before saving.
    let text: String

    @State private var quote: String
    @State private var selectedTag: FragmentTag = .voix
    @State private var why = ""
    @State private var note = ""
    @State private var suggesting = true
    @State private var suggestError: String?

    private let engine = Interrogation()

    init(character: CharacterSheet, text: String) {
        self.character = character
        self.text = text
        _quote = State(initialValue: text)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.woodGradient.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        quoteCard
                        tagSection
                        whySection
                        noteSection
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Garder dans le tiroir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuler") { dismiss() }.tint(Theme.creamDim)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Classer") { file() }
                        .tint(Theme.brass)
                        .font(.body.weight(.semibold))
                        .disabled(quote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .task { await suggest() }
        }
    }

    private var quoteCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Le fragment")
                .font(Theme.body(13, weight: .semibold))
                .foregroundStyle(Theme.brass)
                .textCase(.uppercase).kerning(0.5)
            TextField("Le passage à garder", text: $quote, axis: .vertical)
                .font(Theme.typed(16))
                .foregroundStyle(Theme.ink)
                .tint(Theme.thread)
                .lineLimit(2...10)
                .padding(12)
                .indexCard(elevated: false)
            Text("— \(character.displayName)")
                .font(Theme.body(13))
                .foregroundStyle(Theme.creamDim)
        }
    }

    private var tagSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("L'onglet")
                    .font(Theme.body(13, weight: .semibold))
                    .foregroundStyle(Theme.brass)
                    .textCase(.uppercase).kerning(0.5)
                if suggesting {
                    ProgressView().controlSize(.mini).tint(Theme.brass)
                    Text("suggestion…").font(Theme.body(12)).foregroundStyle(Theme.creamDim)
                }
            }
            FlowTags(selected: $selectedTag)
            if let suggestError {
                Text(suggestError)
                    .font(Theme.body(12))
                    .foregroundStyle(Theme.thread)
            }
        }
    }

    private var whySection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Pourquoi ça compte")
                .font(Theme.body(13, weight: .semibold))
                .foregroundStyle(Theme.brass)
                .textCase(.uppercase).kerning(0.5)
            TextField(suggesting ? "…" : "Ce que ce fragment révèle.", text: $why, axis: .vertical)
                .font(Theme.body(15))
                .foregroundStyle(Theme.ink)
                .tint(Theme.thread)
                .lineLimit(1...4)
                .padding(12)
                .indexCard(elevated: false)
        }
    }

    private var noteSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Ta note (optionnel)")
                .font(Theme.body(13, weight: .semibold))
                .foregroundStyle(Theme.brass)
                .textCase(.uppercase).kerning(0.5)
            TextField("Pour ta scène, ton chapitre, ton souvenir.", text: $note, axis: .vertical)
                .font(Theme.body(15))
                .foregroundStyle(Theme.ink)
                .tint(Theme.thread)
                .lineLimit(1...4)
                .padding(12)
                .indexCard(elevated: false)
        }
    }

    private func suggest() async {
        let brief = CharacterBrief(from: character)
        do {
            let s = try await engine.suggestTag(for: text, character: brief, lang: AppLang.current)
            await MainActor.run {
                if let tag = FragmentTag.parse(s.tag) { selectedTag = tag }
                why = s.why
                suggesting = false
            }
        } catch {
            await MainActor.run {
                suggesting = false
                // A failed suggestion is non-fatal: the writer can pick a tag by hand.
                if case InterrogationError.missingKey = error {
                    suggestError = "Pas de clé API — choisis l'onglet à la main."
                } else {
                    suggestError = "Suggestion impossible — choisis l'onglet à la main."
                }
            }
        }
    }

    private func file() {
        let trimmed = quote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let fragment = Fragment(text: trimmed, tag: selectedTag,
                                why: why.trimmingCharacters(in: .whitespacesAndNewlines),
                                note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        fragment.character = character
        character.fragments.append(fragment)
        context.insert(fragment)
        try? context.save()
        dismiss()
    }
}

/// A wrapping grid of selectable tag stamps.
private struct FlowTags: View {
    @Binding var selected: FragmentTag

    private let columns = [GridItem(.adaptive(minimum: 130), spacing: 8, alignment: .leading)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(FragmentTag.displayOrder) { tag in
                Button {
                    selected = tag
                } label: {
                    TagStamp(tag: tag, selected: selected == tag)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
