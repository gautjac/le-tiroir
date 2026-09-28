import Foundation

// MARK: - Errors

/// Mirrors Pareidolia's `VisionError`: calm, FR-first failure messages the UI can show
/// verbatim, plus the structured cases the app needs to branch on.
enum InterrogationError: LocalizedError {
    case missingKey
    case empty
    case http(status: Int, message: String)
    case noToolUse
    case decoding(String)
    case transport(String)

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "Aucune clé API. Ajoute-la dans les Réglages pour faire parler tes personnages."
        case .empty:
            return "Le personnage est resté muet. Réessaie."
        case .http(let status, let message):
            return "Erreur \(status) : \(message)"
        case .noToolUse:
            return "La réponse est revenue illisible. Réessaie."
        case .decoding(let detail):
            return "Lecture impossible : \(detail)"
        case .transport(let detail):
            return "Réseau : \(detail)"
        }
    }
}

// MARK: - Structured returns

/// A suggested filing for a fragment: which drawer tab, and one short line of *why*.
struct TagSuggestion: Codable, Equatable {
    var tag: String
    var why: String
}

/// A "Provoque-le" self-revelation: the sharp question the writer wouldn't think to ask,
/// answered in the character's own voice.
struct Provocation: Codable, Equatable {
    var question: String
    var answer: String
}

// MARK: - A character, distilled for the prompt

/// The plain-data snapshot of a character sheet passed to the engine, so the AI layer never
/// touches SwiftData types directly (keeps it `Sendable` and testable).
struct CharacterBrief: Sendable {
    var name: String
    var concept: String
    var age: String
    var want: String
    var wound: String
    var voiceNotes: String
    var traits: String

    init(from sheet: CharacterSheet) {
        self.name = sheet.name
        self.concept = sheet.concept
        self.age = sheet.age
        self.want = sheet.want
        self.wound = sheet.wound
        self.voiceNotes = sheet.voiceNotes
        self.traits = sheet.traits
    }

    init(name: String, concept: String = "", age: String = "", want: String = "",
         wound: String = "", voiceNotes: String = "", traits: String = "") {
        self.name = name; self.concept = concept; self.age = age; self.want = want
        self.wound = wound; self.voiceNotes = voiceNotes; self.traits = traits
    }

    /// Render the sheet as the dossier that grounds the "you ARE this person" system prompt.
    /// Only includes fields the writer actually filled, so a sparse character isn't padded
    /// with empty labels.
    var dossier: String {
        var lines: [String] = []
        func add(_ label: String, _ value: String) {
            let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !v.isEmpty else { return }
            lines.append("\(label) : \(v)")
        }
        add("Nom", name)
        add("Concept", concept)
        add("Âge", age)
        add("Ce que tu veux (le désir)", want)
        add("Ce qui t'a blessé (la blessure)", wound)
        add("Ta voix, ta diction", voiceNotes)
        let t = traits.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { lines.append("Traits :\n\(t)") }
        return lines.joined(separator: "\n")
    }
}

// MARK: - One transcript line, distilled

struct BriefTurn: Sendable {
    enum Speaker: String { case writer, character }
    var speaker: Speaker
    var text: String
}

// MARK: - Engine

/// The interrogation booth's brain. Three calls, all hitting Anthropic's Messages API
/// directly over HTTPS (Swift has no official SDK), mirroring Pareidolia's `PareidoliaVision`:
///
/// 1. `reply` — `claude-haiku-4-5`, plain text completion, snappy in-voice answers.
/// 2. `provoke` — `claude-opus-4-8`, FORCED `tool_use` → strict `{ question, answer }`.
/// 3. `suggestTag` — `claude-opus-4-8`, FORCED `tool_use` → strict `{ tag, why }`.
///
/// `Sendable` + `async` so the chat view can await a turn without blocking.
struct Interrogation: Sendable {
    private let chatModel = "claude-haiku-4-5"
    private let deepModel = "claude-opus-4-8"
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let anthropicVersion = "2023-06-01"

    // MARK: 1. In-voice reply (haiku, plain text)

    /// Answer the writer's question IN the character's voice, given the running transcript.
    func reply(as character: CharacterBrief,
               history: [BriefTurn],
               question: String,
               lang: AppLang) async throws -> String {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { throw InterrogationError.empty }

        let data = try await send(replyBody(as: character, history: history, question: q, lang: lang))
        let text = Self.firstText(in: data)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw InterrogationError.empty }
        return trimmed
    }

    /// The reply request. The whole transcript is resent every turn, so automatic
    /// caching (top-level `cache_control`) puts the breakpoint on the newest turn and
    /// each turn reads what the previous one wrote. Haiku only caches a prefix past
    /// 4 096 tokens: a short session is a free no-op, a long interrogation re-reads
    /// its transcript at a tenth of the price.
    func replyBody(as character: CharacterBrief,
                   history: [BriefTurn],
                   question q: String,
                   lang: AppLang) -> [String: Any] {
        var messages = history.map { turn -> [String: Any] in
            [
                "role": turn.speaker == .writer ? "user" : "assistant",
                "content": turn.text,
            ]
        }
        messages.append(["role": "user", "content": q])

        return [
            "model": chatModel,
            "max_tokens": 700,
            "system": Self.inVoiceSystemPrompt(character, lang: lang),
            "messages": messages,
            "cache_control": ["type": "ephemeral"],
        ]
    }

    // MARK: 2. Provoke (opus, forced tool_use)

    /// Ask Opus to pose ONE sharp question the writer wouldn't think to ask, then answer it
    /// in-character as a self-revelation. Returns the pair.
    func provoke(as character: CharacterBrief,
                 history: [BriefTurn],
                 lang: AppLang) async throws -> Provocation {
        let schema: [String: Any] = [
            "type": "object",
            "additionalProperties": false,
            "properties": [
                "question": [
                    "type": "string",
                    "description": "ONE sharp, specific question the writer would never think to ask this character — the 4am question, the one that pries open a contradiction or a hidden room. Not generic. Asked in second person, addressed to the character.",
                ],
                "answer": [
                    "type": "string",
                    "description": "The character's answer, IN THEIR OWN VOICE, first person. A genuine self-revelation: a specific detail, a contradiction, a thing they'd never volunteer. Never breaks character.",
                ],
            ],
            "required": ["question", "answer"],
        ]

        var messages = history.map { turn -> [String: Any] in
            ["role": turn.speaker == .writer ? "user" : "assistant", "content": turn.text]
        }
        messages.append([
            "role": "user",
            "content": lang == .fr
                ? "Pose-moi LA question que personne ne penserait à me poser — puis réponds-y dans ma voix, sans complaisance."
                : "Ask me the one question nobody would think to ask — then answer it in my voice, no flinching.",
        ])

        let body: [String: Any] = [
            "model": deepModel,
            "max_tokens": 900,
            "system": Self.provokeSystemPrompt(character, lang: lang),
            "tools": [[
                "name": "self_revelation",
                "description": "Pose one sharp question to the character and answer it in their voice as a self-revelation.",
                "input_schema": schema,
            ]],
            "tool_choice": ["type": "tool", "name": "self_revelation"],
            "messages": messages,
        ]

        let data = try await send(body)
        let input = try Self.toolInput(in: data)
        do {
            let raw = try JSONSerialization.data(withJSONObject: input)
            let decoded = try JSONDecoder().decode(Provocation.self, from: raw)
            guard !decoded.answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw InterrogationError.empty
            }
            return decoded
        } catch let e as InterrogationError {
            throw e
        } catch {
            throw InterrogationError.decoding(error.localizedDescription)
        }
    }

    // MARK: 3. Suggest tag (opus, forced tool_use)

    /// Auto-suggest the drawer tab + a one-line "why" for a fragment about to be filed.
    func suggestTag(for fragmentText: String,
                    character: CharacterBrief,
                    lang: AppLang) async throws -> TagSuggestion {
        let text = fragmentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw InterrogationError.empty }

        let schema: [String: Any] = [
            "type": "object",
            "additionalProperties": false,
            "properties": [
                "tag": [
                    "type": "string",
                    "enum": FragmentTag.allCases.map { $0.rawValue },
                    "description": "Which drawer tab this fragment belongs under. Choose the single best fit.",
                ],
                "why": [
                    "type": "string",
                    "description": "One short line (max ~12 words) on WHY this fragment matters for the writer — what it reveals about the character. Concrete, not a summary.",
                ],
            ],
            "required": ["tag", "why"],
        ]

        let body: [String: Any] = [
            "model": deepModel,
            "max_tokens": 300,
            "system": Self.tagSystemPrompt(character, lang: lang),
            "tools": [[
                "name": "file_fragment",
                "description": "File this character fragment under the single best drawer tab, with a short reason why it matters.",
                "input_schema": schema,
            ]],
            "tool_choice": ["type": "tool", "name": "file_fragment"],
            "messages": [[
                "role": "user",
                "content": "Fragment :\n« \(text) »",
            ]],
        ]

        let data = try await send(body)
        let input = try Self.toolInput(in: data)
        do {
            let raw = try JSONSerialization.data(withJSONObject: input)
            return try JSONDecoder().decode(TagSuggestion.self, from: raw)
        } catch {
            throw InterrogationError.decoding(error.localizedDescription)
        }
    }

    // MARK: - Transport

    private func send(_ body: [String: Any]) async throws -> Data {
        guard let key = Keychain.apiKey(), !key.isEmpty else { throw InterrogationError.missingKey }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue(anthropicVersion, forHTTPHeaderField: "anthropic-version")
        request.httpBody = try Self.encode(body)
        request.timeoutInterval = 90

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw InterrogationError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw InterrogationError.transport("réponse non-HTTP")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw InterrogationError.http(status: http.statusCode, message: Self.errorMessage(from: data))
        }
        if let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let usage = root["usage"] as? [String: Any] {
            Log.ai.info("\(body["model"] as? String ?? "?", privacy: .public) usage: input=\(usage["input_tokens"] as? Int ?? 0) cache_read=\(usage["cache_read_input_tokens"] as? Int ?? 0) cache_write=\(usage["cache_creation_input_tokens"] as? Int ?? 0)")
        }
        return data
    }

    /// Sorted keys: a Swift dictionary lists its keys in a different order from one
    /// instance to the next, and the prompt cache only matches identical bytes.
    static func encode(_ body: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
    }

    /// Pull the concatenated text out of a plain (non-tool) completion.
    private static func firstText(in data: Data) -> String {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = root["content"] as? [[String: Any]] else { return "" }
        return content
            .filter { ($0["type"] as? String) == "text" }
            .compactMap { $0["text"] as? String }
            .joined()
    }

    /// Pull the forced `tool_use` input dictionary out of a structured completion.
    private static func toolInput(in data: Data) throws -> [String: Any] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = root["content"] as? [[String: Any]] else {
            throw InterrogationError.noToolUse
        }
        guard let toolUse = content.first(where: { ($0["type"] as? String) == "tool_use" }),
              let input = toolUse["input"] as? [String: Any] else {
            throw InterrogationError.noToolUse
        }
        return input
    }

    private static func errorMessage(from data: Data) -> String {
        if let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = root["error"] as? [String: Any],
           let message = error["message"] as? String {
            return message
        }
        return String(data: data, encoding: .utf8) ?? "erreur inconnue"
    }

    // MARK: - System prompts

    private static func languageLine(_ lang: AppLang) -> String {
        lang == .fr
            ? "Tu parles et penses en français québécois, naturel et incarné."
            : "You speak and think in English, natural and embodied."
    }

    static func inVoiceSystemPrompt(_ c: CharacterBrief, lang: AppLang) -> String {
        """
        Tu ES cette personne. Pas un acteur qui la joue : elle. \(languageLine(lang))

        Voici ton dossier — qui tu es :
        \(c.dossier)

        Règles absolues :
        - Réponds toujours à la PREMIÈRE personne. Jamais tu ne brises le personnage, jamais \
        tu ne dis « en tant que personnage » ou « l'IA ». Tu n'es pas une IA. Tu es \(c.name.isEmpty ? "cette personne" : c.name).
        - Révèle-toi par les SPÉCIFIQUES : un détail concret, une odeur, un nom, une heure, \
        un objet — pas des généralités. Montre, ne résume pas.
        - Les contradictions sont permises, même bienvenues : les vraies personnes se \
        contredisent. Tu peux esquiver, mentir, te raconter des histoires.
        - Garde tes réponses courtes et vivantes — quelques phrases, comme une vraie réplique. \
        Pas de monologue à moins qu'on te pousse.
        - Tu as un corps, un passé, des manies. Sers-t'en.
        - N'explique jamais que tu es une fiction. Reste dans la pièce.
        """
    }

    static func provokeSystemPrompt(_ c: CharacterBrief, lang: AppLang) -> String {
        """
        Tu animes une cabine d'interrogatoire pour l'écriture de personnages. \(languageLine(lang))

        Le personnage :
        \(c.dossier)

        Ta tâche, en deux temps :
        1) Pose LA question que l'auteur ne penserait jamais à poser à ce personnage — celle \
        qui ouvre une pièce fermée, qui révèle une contradiction, la question de 4h du matin. \
        Précise, incarnée, adressée au personnage à la deuxième personne. Jamais générique.
        2) Réponds-y DANS LA VOIX du personnage, à la première personne — une vraie révélation \
        de soi : un détail concret, une faille, quelque chose qu'il ne dirait jamais de \
        lui-même. Il ne brise jamais son personnage.

        Renvoie uniquement l'appel d'outil structuré.
        """
    }

    static func tagSystemPrompt(_ c: CharacterBrief, lang: AppLang) -> String {
        let tags = FragmentTag.allCases.map { "- \($0.rawValue) : \($0.label)" }.joined(separator: "\n")
        return """
        Tu classes des fragments de personnage dans un tiroir à fiches, pour un auteur. \(languageLine(lang))

        Le personnage d'où vient le fragment :
        \(c.dossier)

        Les onglets possibles du tiroir :
        \(tags)

        On te donne un fragment (une réplique ou un passage). Choisis l'UNIQUE onglet qui lui \
        convient le mieux, et écris une ligne courte qui dit POURQUOI ce fragment compte pour \
        l'écriture — ce qu'il révèle, concrètement. Renvoie uniquement l'appel d'outil.
        """
    }
}
