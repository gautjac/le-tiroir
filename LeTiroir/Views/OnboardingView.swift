import SwiftUI

/// A light, skippable first-run: three cards explaining the loop — make a character, interview
/// them, keep the good bits in the drawer — ending with a place to paste the API key.
struct OnboardingView: View {
    var onFinish: () -> Void
    @State private var page = 0
    @State private var apiKeyField = ""

    private let pages: [(symbol: String, title: String, body: String)] = [
        ("person.crop.rectangle.stack",
         "Fais une fiche",
         "Un nom, un concept, un désir, une blessure, quelques notes de voix. Le squelette d'un personnage — assez pour le faire respirer."),
        ("bubble.left.and.bubble.right",
         "Interroge-le",
         "Demande-lui n'importe quoi. Il répond dans sa voix, improvise ce que tu n'aurais jamais songé à écrire : la pensée de 4h, le mensonge qu'il se raconte, un tic, un souvenir enfoui."),
        ("tray.full",
         "Garde le meilleur",
         "Toute réponse qui vaut la peine, glisse-la dans le tiroir. L'IA propose un onglet, tu ajustes. Ça devient ta matière brute, classée, prête à servir."),
    ]

    var body: some View {
        ZStack {
            Theme.woodGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                if page < pages.count {
                    storyPage(pages[page])
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                        .id(page)
                } else {
                    keyPage
                        .transition(.opacity)
                }
                Spacer()
                controls
            }
            .padding(28)
        }
    }

    private func storyPage(_ p: (symbol: String, title: String, body: String)) -> some View {
        VStack(spacing: 22) {
            Image(systemName: p.symbol)
                .font(.system(size: 58, weight: .light))
                .foregroundStyle(Theme.brass)
                .shadow(color: Theme.brass.opacity(0.35), radius: 16)
            Text(p.title)
                .font(Theme.display(30, weight: .semibold))
                .foregroundStyle(Theme.cream)
                .multilineTextAlignment(.center)
            Text(p.body)
                .font(Theme.body(17))
                .foregroundStyle(Theme.creamDim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 8)
        }
    }

    private var keyPage: some View {
        VStack(spacing: 18) {
            Image(systemName: "key.fill")
                .font(.system(size: 50, weight: .light))
                .foregroundStyle(Theme.brass)
            Text("Une dernière chose")
                .font(Theme.display(28, weight: .semibold))
                .foregroundStyle(Theme.cream)
            Text("Le Tiroir utilise ta propre clé Anthropic. Colle-la ici (ou plus tard dans les Réglages). Elle reste sur ton appareil.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.creamDim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            SecureField("sk-ant-…", text: $apiKeyField)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(Theme.body(15))
                .foregroundStyle(Theme.ink)
                .tint(Theme.thread)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.card))
            Text("Tes personnages sont des fictions improvisées.")
                .font(Theme.body(12))
                .foregroundStyle(Theme.creamDim.opacity(0.8))
        }
    }

    private var controls: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                ForEach(0...pages.count, id: \.self) { i in
                    Circle()
                        .fill(i == page ? Theme.brass : Theme.creamDim.opacity(0.4))
                        .frame(width: 7, height: 7)
                }
            }

            Button {
                advance()
            } label: {
                Text(page < pages.count ? "Suivant" : "Commencer")
                    .font(Theme.body(16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
            }
            .buttonStyle(PrimaryButton())

            if page < pages.count {
                Button("Passer") { jumpToKey() }
                    .font(Theme.body(14))
                    .foregroundStyle(Theme.creamDim)
            }
        }
    }

    private func advance() {
        if page < pages.count {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { page += 1 }
        } else {
            finish()
        }
    }

    private func jumpToKey() {
        withAnimation { page = pages.count }
    }

    private func finish() {
        let trimmed = apiKeyField.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { Keychain.setAPIKey(trimmed) }
        onFinish()
    }
}
