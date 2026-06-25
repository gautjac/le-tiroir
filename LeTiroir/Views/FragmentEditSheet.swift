import SwiftUI
import SwiftData

/// Edit a fragment already filed in le tiroir — retag it, fix the "why", change the note, or
/// adjust the quote. (Filing happens in `FileFragmentSheet`; this is the after-the-fact pass.)
struct FragmentEditSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Bindable var fragment: Fragment

    @State private var tag: FragmentTag
    @State private var quote: String
    @State private var why: String
    @State private var note: String

    init(fragment: Fragment) {
        self.fragment = fragment
        _tag = State(initialValue: fragment.tag)
        _quote = State(initialValue: fragment.text)
        _why = State(initialValue: fragment.why)
        _note = State(initialValue: fragment.note)
    }

    private let columns = [GridItem(.adaptive(minimum: 130), spacing: 8, alignment: .leading)]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.woodGradient.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        labeled("Le fragment") {
                            TextField("Le passage", text: $quote, axis: .vertical)
                                .font(Theme.typed(16)).lineLimit(2...10)
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            sectionTitle("L'onglet")
                            LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                                ForEach(FragmentTag.displayOrder) { t in
                                    Button { tag = t } label: {
                                        TagStamp(tag: t, selected: tag == t)
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                        labeled("Pourquoi ça compte") {
                            TextField("Ce que ça révèle.", text: $why, axis: .vertical)
                                .font(Theme.body(15)).lineLimit(1...4)
                        }
                        labeled("Ta note") {
                            TextField("Optionnel.", text: $note, axis: .vertical)
                                .font(Theme.body(15)).lineLimit(1...4)
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("La fiche")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuler") { dismiss() }.tint(Theme.creamDim)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Enregistrer") { save() }
                        .tint(Theme.brass).font(.body.weight(.semibold))
                        .disabled(quote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func sectionTitle(_ t: String) -> some View {
        Text(t)
            .font(Theme.body(13, weight: .semibold))
            .foregroundStyle(Theme.brass)
            .textCase(.uppercase).kerning(0.5)
    }

    private func labeled<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            sectionTitle(title)
            content()
                .foregroundStyle(Theme.ink)
                .tint(Theme.thread)
                .padding(12)
                .indexCard(elevated: false)
        }
    }

    private func save() {
        let trimmed = quote.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        fragment.text = trimmed
        fragment.tag = tag
        fragment.why = why.trimmingCharacters(in: .whitespacesAndNewlines)
        fragment.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        try? context.save()
        dismiss()
    }
}
