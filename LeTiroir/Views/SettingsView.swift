import SwiftUI

/// Réglages — where the writer pastes their own Anthropic API key (stored in the Keychain),
/// plus the honest line about the characters being improvised fiction. The key never leaves
/// the device except as the `x-api-key` header on the interview calls the writer makes.
struct SettingsView: View {
    @State private var apiKeyField = ""
    @State private var hasStoredKey = Keychain.hasAPIKey
    @State private var savedFlash = false

    var body: some View {
        ZStack {
            Theme.woodGradient.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Réglages")
                        .font(Theme.display(30, weight: .semibold))
                        .foregroundStyle(Theme.cream)
                        .padding(.top, 6)

                    keySection
                    aboutSection
                }
                .padding(20)
            }
        }
    }

    private var keySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Clé API Anthropic")
                .font(Theme.body(16, weight: .semibold))
                .foregroundStyle(Theme.cream)
            Text("Le Tiroir utilise ta propre clé Anthropic pour faire parler tes personnages. Elle reste sur ton appareil, dans le trousseau — jamais partagée.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.creamDim)
                .fixedSize(horizontal: false, vertical: true)

            SecureField(hasStoredKey ? "••••••••••••••••" : "sk-ant-…", text: $apiKeyField)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(Theme.body(15))
                .foregroundStyle(Theme.ink)
                .tint(Theme.thread)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.card))

            HStack(spacing: 12) {
                Button {
                    saveKey()
                } label: {
                    Text(savedFlash ? "Enregistrée ✓" : "Enregistrer")
                        .font(Theme.body(15, weight: .semibold))
                        .padding(.horizontal, 20).padding(.vertical, 11)
                }
                .buttonStyle(PrimaryButton())
                .disabled(apiKeyField.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if hasStoredKey {
                    Button(role: .destructive) {
                        Keychain.deleteAPIKey()
                        apiKeyField = ""
                        hasStoredKey = false
                    } label: {
                        Text("Effacer")
                            .font(Theme.body(15, weight: .semibold))
                            .padding(.horizontal, 18).padding(.vertical, 11)
                    }
                    .buttonStyle(SecondaryButton())
                    .tint(Theme.thread)
                }
            }

            if hasStoredKey {
                Label("Une clé est en place.", systemImage: "key.fill")
                    .font(Theme.body(13))
                    .foregroundStyle(Theme.brass)
            }
        }
        .padding(18)
        .panelSurface()
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("À propos")
                .font(Theme.body(16, weight: .semibold))
                .foregroundStyle(Theme.cream)
            Text("Le Tiroir est une cabine d'interrogatoire pour tes personnages. Tu fais une fiche, puis tu l'interroges — et il te répond dans sa voix. Garde ce qui mérite de l'être : ça rejoint le tiroir, classé, prêt pour l'écriture.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.creamDim)
                .fixedSize(horizontal: false, vertical: true)
            Label("Tes personnages sont des fictions improvisées par l'IA. Rien de ce qu'ils disent n'est vrai ni vérifié — c'est de la matière brute, à toi de la façonner.", systemImage: "exclamationmark.bubble")
                .font(Theme.body(13))
                .foregroundStyle(Theme.brass)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
            Text("Atelier · Le Tiroir v1.0")
                .font(Theme.body(12))
                .foregroundStyle(Theme.creamDim.opacity(0.7))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panelSurface()
    }

    private func saveKey() {
        guard Keychain.setAPIKey(apiKeyField) else { return }
        apiKeyField = ""
        hasStoredKey = Keychain.hasAPIKey
        withAnimation { savedFlash = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { savedFlash = false }
        }
    }
}
