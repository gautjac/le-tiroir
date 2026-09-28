import XCTest
@testable import LeTiroir

/// Prompt caching on the in-voice chat. Each turn resends the whole transcript with
/// automatic caching on, so turn N+1 must repeat turn N's request byte for byte up to
/// turn N's last message — and every body must encode to the same bytes each time.
///
/// Set `CACHE_DUMP_DIR` (`TEST_RUNNER_CACHE_DUMP_DIR=… xcodebuild test`) to also write
/// the exact wire bodies for a live cache check: `short.json` (a fresh session, under
/// Haiku's 4 096-token floor) and `1.json` / `2.json` (turns N and N+1 of a long one).
final class PromptCacheTests: XCTestCase {

    private let engine = Interrogation()

    private let character = CharacterBrief(
        name: "Rose-Aimée Cormier",
        concept: "Ancienne téléphoniste de Bouctouche, veuve, tient la cantine du quai l'été.",
        age: "71 ans",
        want: "Que son fils revienne de Calgary avant qu'elle vende la maison.",
        wound: "Elle a écouté, au standard, l'appel qui annonçait la noyade de son frère — et n'a rien dit à personne pendant deux jours.",
        voiceNotes: "Chiac doux, phrases courtes, répond souvent par une question. Parle de la météo quand ça devient trop proche.",
        traits: "- compte la monnaie deux fois\n- garde les écouteurs du vieux standard dans un tiroir\n- rit avant les mauvaises nouvelles")

    /// A plausible interrogation: short writer questions, answers of a few sentences.
    private let exchanges: [(String, String)] = [
        ("Qu'est-ce que tu fais, le matin, avant d'ouvrir la cantine ?",
         "Je fais le café dans la vieille cafetière, celle qui siffle. Je regarde le quai. Si les bateaux sont déjà partis, je sais que la journée va être tranquille, pis j'aime pas ça, les journées tranquilles. Ça laisse trop de place."),
        ("Trop de place pour quoi ?",
         "Pour penser, voyons. T'as jamais remarqué que le silence, ça a un goût ? Le mien goûte le sel pis le fil de cuivre. Je compte la monnaie deux fois, ça occupe les mains."),
        ("Parle-moi du standard.",
         "Quarante-deux fiches, deux rangées. J'avais dix-neuf ans. Tout le village passait par mes doigts — les naissances, les chicanes, les docteurs à trois heures du matin. On disait que j'étais discrète. J'étais pas discrète, j'étais pleine."),
        ("Pleine de quoi ?",
         "De ce que j'avais entendu. Tu gardes ça où, toi, les secrets des autres ? Moi je les pliais comme du linge. Il y en a que j'ai jamais dépliés."),
        ("Ton fils, il t'appelle ?",
         "Le dimanche, des fois. Il dit « Mom » comme les Anglais. Il me parle du prix des maisons à Calgary comme si je voulais savoir. Je lui parle de la météo. On est bons là-dedans, nous deux, la météo."),
        ("Pourquoi tu veux vendre la maison ?",
         "Qui c'est qui t'a dit que je voulais la vendre ? J'ai mis une pancarte, c'est pas pareil. Une pancarte, c'est une question. Je veux voir qui va répondre."),
        ("Et si personne ne répond ?",
         "Ben là, j'aurai ma réponse, han. Je rirai un peu, pis je rentrerai la pancarte dans la remise avec les bouées. Je ris toujours avant les mauvaises nouvelles, c'est plus fort que moi."),
        ("Tu gardes quoi dans le tiroir de la cuisine ?",
         "Des élastiques, des coupons expirés, pis les écouteurs du standard. Le fil est tout fendillé. Des fois je les mets, juste pour entendre le vide. C'est pas fou, ça. C'est de la pratique."),
    ]

    /// `rounds` exchanges of history, as the view distills them.
    private func history(rounds: Int) -> [BriefTurn] {
        (0..<rounds).flatMap { i -> [BriefTurn] in
            let (q, a) = exchanges[i % exchanges.count]
            let pass = i / exchanges.count
            let suffix = pass == 0 ? "" : " (encore, \(pass + 1)e fois)"
            return [BriefTurn(speaker: .writer, text: q + suffix),
                    BriefTurn(speaker: .character, text: a)]
        }
    }

    private func object(_ data: Data) throws -> [String: Any] {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func dump(_ data: Data, as name: String) throws {
        guard let dir = ProcessInfo.processInfo.environment["CACHE_DUMP_DIR"], !dir.isEmpty else { return }
        let folder = URL(fileURLWithPath: dir, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: folder.appendingPathComponent(name))
    }

    // MARK: -

    func testDictionaryBodiesEncodeToTheSameBytes() throws {
        // Fresh dictionary instances, same content: one encoding, every time.
        let encodings = try Set((0..<40).map { _ in
            try Interrogation.encode(engine.replyBody(as: character, history: history(rounds: 3),
                                                      question: "Et ton frère ?", lang: .fr))
        })
        XCTAssertEqual(encodings.count, 1)
    }

    func testReplyUsesAutomaticCaching() throws {
        let body = try object(Interrogation.encode(
            engine.replyBody(as: character, history: [], question: "Bonjour.", lang: .fr)))
        let marker = try XCTUnwrap(body["cache_control"] as? [String: Any])
        XCTAssertEqual(marker["type"] as? String, "ephemeral")
    }

    func testNextTurnRepeatsThePreviousTurnVerbatim() throws {
        let past = history(rounds: 60)
        let question = "Et ton frère, tu lui parles encore ?"
        let answer = "Au cimetière, oui. Il répond pas plus qu'avant, remarque. Il a toujours été économe de ses mots."
        let followUp = "Qu'est-ce que tu lui dirais, s'il répondait ?"

        let turnN = try Interrogation.encode(
            engine.replyBody(as: character, history: past, question: question, lang: .fr))
        let turnN1 = try Interrogation.encode(
            engine.replyBody(as: character,
                             history: past + [BriefTurn(speaker: .writer, text: question),
                                              BriefTurn(speaker: .character, text: answer)],
                             question: followUp, lang: .fr))

        let a = try object(turnN), b = try object(turnN1)
        XCTAssertEqual(a["system"] as? String, b["system"] as? String)
        XCTAssertEqual(a["model"] as? String, b["model"] as? String)

        let msgsA = try XCTUnwrap(a["messages"] as? [[String: Any]])
        let msgsB = try XCTUnwrap(b["messages"] as? [[String: Any]])
        XCTAssertEqual(msgsB.count, msgsA.count + 2)
        for (i, m) in msgsA.enumerated() {
            XCTAssertEqual(try Interrogation.encode(m), try Interrogation.encode(msgsB[i]), "message \(i) differs")
        }

        try dump(turnN, as: "1.json")
        try dump(turnN1, as: "2.json")
        try dump(Interrogation.encode(engine.replyBody(as: character, history: history(rounds: 3),
                                                       question: question, lang: .fr)),
                 as: "short.json")
    }
}
