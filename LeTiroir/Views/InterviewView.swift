import SwiftUI
import SwiftData

/// The interview — the core. The writer asks; the character answers in voice. Each character
/// reply can be long-pressed (or any passage selected) to file it into le tiroir. A
/// "Provoque-le" button summons the 4am question + self-revelation.
struct InterviewView: View {
    @Environment(\.modelContext) private var context
    @Bindable var character: CharacterSheet

    @State private var draft = ""
    @State private var thinking = false
    @State private var provoking = false
    @State private var error: String?
    @State private var filing: FilingTarget?
    @FocusState private var inputFocused: Bool

    private let engine = Interrogation()

    var body: some View {
        ZStack {
            Theme.woodGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                transcript
                inputBar
            }
        }
        .navigationTitle(character.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    provoke()
                } label: {
                    Label("Provoque-le", systemImage: "moon.stars.fill")
                        .font(.system(size: 14, weight: .semibold))
                }
                .tint(Theme.brass)
                .disabled(thinking || provoking)
            }
        }
        .sheet(item: $filing) { target in
            FileFragmentSheet(character: character, text: target.text)
        }
        .alert("Le réseau a flanché", isPresented: errorBinding, presenting: error) { _ in
            Button("OK", role: .cancel) { error = nil }
        } message: { msg in
            Text(msg)
        }
    }

    // MARK: Transcript

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    if character.orderedTurns.isEmpty && !thinking && !provoking {
                        opener
                    }
                    ForEach(character.orderedTurns) { turn in
                        TurnBubble(turn: turn, characterName: character.displayName) {
                            filing = FilingTarget(text: turn.text)
                        }
                        .id(turn.id)
                    }
                    if thinking || provoking {
                        ThinkingBubble(provoking: provoking)
                            .id("thinking")
                    }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: character.turns.count) { _, _ in scrollToEnd(proxy) }
            .onChange(of: thinking) { _, _ in scrollToEnd(proxy) }
            .onChange(of: provoking) { _, _ in scrollToEnd(proxy) }
        }
    }

    private var opener: some View {
        VStack(spacing: 12) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(Theme.brass)
            Text("\(character.displayName) attend ta question.")
                .font(Theme.display(20, weight: .semibold))
                .foregroundStyle(Theme.cream)
                .multilineTextAlignment(.center)
            Text("Demande n'importe quoi. Il répondra dans sa voix. Ce qui vaut la peine d'être gardé, glisse-le dans le tiroir d'un appui long.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.creamDim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
        }
        .padding(.top, 40)
        .padding(.bottom, 8)
    }

    // MARK: Input

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Pose ta question…", text: $draft, axis: .vertical)
                .font(Theme.body(16))
                .foregroundStyle(Theme.ink)
                .tint(Theme.thread)
                .lineLimit(1...5)
                .focused($inputFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.card)
                )

            Button {
                ask()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.walnut)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(canSend ? Theme.brass : Theme.brass.opacity(0.4)))
            }
            .disabled(!canSend)
            .accessibilityLabel("Envoyer")
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Theme.walnut.opacity(0.95))
        .overlay(Rectangle().fill(Theme.hair).frame(height: 1), alignment: .top)
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !thinking && !provoking
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    }

    // MARK: Actions

    private func ask() {
        let question = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !thinking, !provoking else { return }

        let writerTurn = InterviewTurn(role: .writer, text: question)
        writerTurn.character = character
        character.turns.append(writerTurn)
        context.insert(writerTurn)
        try? context.save()

        draft = ""
        thinking = true

        let brief = CharacterBrief(from: character)
        let history = historySnapshot(upTo: writerTurn)

        Task {
            do {
                let reply = try await engine.reply(as: brief, history: history,
                                                    question: question, lang: AppLang.current)
                await MainActor.run {
                    let turn = InterviewTurn(role: .character, text: reply)
                    turn.character = character
                    character.turns.append(turn)
                    context.insert(turn)
                    try? context.save()
                    thinking = false
                }
            } catch {
                await MainActor.run {
                    thinking = false
                    self.error = (error as? InterrogationError)?.errorDescription ?? error.localizedDescription
                }
            }
        }
    }

    private func provoke() {
        guard !thinking, !provoking else { return }
        inputFocused = false
        provoking = true

        let brief = CharacterBrief(from: character)
        let history = character.orderedTurns.map {
            BriefTurn(speaker: $0.role == .writer ? .writer : .character, text: $0.text)
        }

        Task {
            do {
                let prov = try await engine.provoke(as: brief, history: history, lang: AppLang.current)
                await MainActor.run {
                    let turn = InterviewTurn(role: .character, text: prov.answer,
                                             isProvocation: true, provocationQuestion: prov.question)
                    turn.character = character
                    character.turns.append(turn)
                    context.insert(turn)
                    try? context.save()
                    provoking = false
                }
            } catch {
                await MainActor.run {
                    provoking = false
                    self.error = (error as? InterrogationError)?.errorDescription ?? error.localizedDescription
                }
            }
        }
    }

    /// All turns strictly before `turn`, distilled for the prompt. (The new question is sent
    /// separately by `reply`, so it must not be duplicated in the history.)
    private func historySnapshot(upTo turn: InterviewTurn) -> [BriefTurn] {
        character.orderedTurns
            .filter { $0.createdAt < turn.createdAt }
            .map { BriefTurn(speaker: $0.role == .writer ? .writer : .character, text: $0.text) }
    }

    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            withAnimation(.easeOut(duration: 0.25)) {
                if thinking || provoking {
                    proxy.scrollTo("thinking", anchor: .bottom)
                } else if let last = character.orderedTurns.last {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }
}

/// Wrapper so a piece of text can drive the filing sheet via `.sheet(item:)`.
private struct FilingTarget: Identifiable {
    let id = UUID()
    let text: String
}

// MARK: - Turn bubble

private struct TurnBubble: View {
    let turn: InterviewTurn
    let characterName: String
    var onFile: () -> Void

    var body: some View {
        if turn.role == .writer {
            HStack {
                Spacer(minLength: 48)
                Text(turn.text)
                    .font(Theme.body(16))
                    .foregroundStyle(Theme.cream)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.walnutLight)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Theme.hair, lineWidth: 1)
                    )
            }
        } else {
            HStack {
                characterReply
                Spacer(minLength: 32)
            }
        }
    }

    private var characterReply: some View {
        VStack(alignment: .leading, spacing: 8) {
            if turn.isProvocation, let q = turn.provocationQuestion {
                HStack(spacing: 6) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 11))
                    Text(q)
                        .font(Theme.body(13, weight: .semibold))
                        .italic()
                }
                .foregroundStyle(Theme.thread)
                .fixedSize(horizontal: false, vertical: true)
                Rectangle().fill(Theme.brassDeep.opacity(0.2)).frame(height: 1)
            }
            // The character's words, set in the typewriter/serif voice and selectable.
            Text(turn.text)
                .font(Theme.typed(16))
                .foregroundStyle(Theme.ink)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onFile) {
                Label("Garder dans le tiroir", systemImage: "tray.and.arrow.down")
                    .font(Theme.body(12, weight: .semibold))
                    .foregroundStyle(Theme.brassDeep)
            }
            .padding(.top, 2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .indexCard()
        .contextMenu {
            Button(action: onFile) {
                Label("Garder dans le tiroir", systemImage: "tray.and.arrow.down")
            }
            Button {
                UIPasteboard.general.string = turn.text
            } label: {
                Label("Copier", systemImage: "doc.on.doc")
            }
        }
    }
}

// MARK: - Thinking indicator

private struct ThinkingBubble: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var provoking: Bool
    @State private var phase = 0
    @State private var timer: Timer?

    var body: some View {
        HStack {
            HStack(spacing: 7) {
                if provoking {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.thread)
                    Text("Il cherche au fond…")
                        .font(Theme.body(13))
                        .foregroundStyle(Theme.inkDim)
                } else {
                    ForEach(0..<3) { i in
                        Circle()
                            .fill(Theme.brassDeep)
                            .frame(width: 7, height: 7)
                            .opacity(reduceMotion ? 0.7 : (phase == i ? 1 : 0.3))
                    }
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .indexCard()
            Spacer(minLength: 32)
        }
        .onAppear {
            guard !reduceMotion, !provoking else { return }
            let t = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { _ in
                phase = (phase + 1) % 3
            }
            timer = t
        }
        .onDisappear {
            timer?.invalidate()
            timer = nil
        }
    }
}
