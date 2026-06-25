import SwiftUI
import SwiftData

/// The character sheet editor — used both to create a new character and to edit an existing
/// one. A stack of cream fields on the walnut ground: name, concept, age, the WANT, the
/// WOUND, voice notes, free-form traits.
struct CharacterEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    /// The character being edited, or `nil` when creating.
    let character: CharacterSheet?

    @State private var name = ""
    @State private var concept = ""
    @State private var age = ""
    @State private var want = ""
    @State private var wound = ""
    @State private var voiceNotes = ""
    @State private var traits = ""

    private var isEditing: Bool { character != nil }
    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.woodGradient.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        field(title: "Nom", placeholder: "Comment s'appelle-t-il ?", text: $name)
                        field(title: "Concept", placeholder: "Un curé défroqué qui répare des montres.", text: $concept)
                        field(title: "Âge", placeholder: "La cinquantaine, 27, vieux comme le monde…", text: $age)
                        field(title: "Le désir — ce qu'il poursuit",
                              placeholder: "Ce qu'il veut, ce vers quoi il tend.",
                              text: $want, multiline: true)
                        field(title: "La blessure — ce qui l'a marqué",
                              placeholder: "Ce qui l'a blessé, ce qu'il porte.",
                              text: $wound, multiline: true)
                        field(title: "La voix, la diction",
                              placeholder: "Comment il parle : débit, tics de langage, registre, silences.",
                              text: $voiceNotes, multiline: true)
                        field(title: "Traits (un par ligne)",
                              placeholder: "Fume des roulées.\nNe regarde jamais dans les yeux.\nMent sur son âge.",
                              text: $traits, multiline: true)

                        Text("Tes personnages sont des fictions improvisées. Ce que tu écris ici sert à les faire parler — rien n'est vrai tant que tu ne le gardes pas.")
                            .font(Theme.body(12))
                            .foregroundStyle(Theme.creamDim)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 4)
                    }
                    .padding(18)
                }
            }
            .navigationTitle(isEditing ? "La fiche" : "Nouveau personnage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuler") { dismiss() }.tint(Theme.creamDim)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isEditing ? "Enregistrer" : "Créer") { save() }
                        .tint(Theme.brass)
                        .font(.body.weight(.semibold))
                        .disabled(!canSave)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func field(title: String, placeholder: String, text: Binding<String>, multiline: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(Theme.body(13, weight: .semibold))
                .foregroundStyle(Theme.brass)
                .textCase(.uppercase)
                .kerning(0.5)
            Group {
                if multiline {
                    TextField(placeholder, text: text, axis: .vertical)
                        .lineLimit(3...8)
                } else {
                    TextField(placeholder, text: text)
                }
            }
            .font(Theme.body(15))
            .foregroundStyle(Theme.ink)
            .tint(Theme.thread)
            .padding(12)
            .indexCard(elevated: false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func load() {
        guard let c = character else { return }
        name = c.name; concept = c.concept; age = c.age
        want = c.want; wound = c.wound; voiceNotes = c.voiceNotes; traits = c.traits
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        if let c = character {
            c.name = trimmedName; c.concept = concept; c.age = age
            c.want = want; c.wound = wound; c.voiceNotes = voiceNotes; c.traits = traits
        } else {
            let c = CharacterSheet(name: trimmedName, concept: concept, age: age,
                                   want: want, wound: wound, voiceNotes: voiceNotes, traits: traits)
            context.insert(c)
        }
        try? context.save()
        dismiss()
    }
}
