import XCTest
@testable import LeTiroir

/// A lightweight stand-in for a filed fragment so the pure filter logic can be exercised
/// without spinning up a SwiftData container.
private struct StubFragment: FragmentLike {
    var tag: FragmentTag
    var characterID: UUID?
    var filedAt: Date
}

final class FragmentLogicTests: XCTestCase {

    // MARK: - FragmentTag.parse

    func testParseAcceptsCanonicalRawValues() {
        for tag in FragmentTag.allCases {
            XCTAssertEqual(FragmentTag.parse(tag.rawValue), tag,
                           "Canonical raw value must round-trip: \(tag.rawValue)")
        }
    }

    func testParseIsForgivingOfAccentsAndSeparators() {
        XCTAssertEqual(FragmentTag.parse("Pensée de 4h"), .penseeDe4h)
        XCTAssertEqual(FragmentTag.parse("pensee_de_4h"), .penseeDe4h)
        XCTAssertEqual(FragmentTag.parse("  PENSEE-DE-4H  "), .penseeDe4h)
        XCTAssertEqual(FragmentTag.parse("mensonge qu'il se raconte"), .mensongeQuIlSeRaconte)
        XCTAssertEqual(FragmentTag.parse("Blessure"), .blessure)
    }

    func testParseReturnsNilForGibberish() {
        XCTAssertNil(FragmentTag.parse(""))
        XCTAssertNil(FragmentTag.parse("   "))
        XCTAssertNil(FragmentTag.parse("xyzzy-not-a-tag"))
    }

    func testRawValuesAreStableAndUnique() {
        // Stored fragments depend on these strings never changing under them.
        let raws = FragmentTag.allCases.map { $0.rawValue }
        XCTAssertEqual(Set(raws).count, raws.count, "Raw values must be unique")
        XCTAssertTrue(raws.contains("mensonge-qu-il-se-raconte"))
        XCTAssertTrue(raws.contains("pensee-de-4h"))
        XCTAssertTrue(raws.contains("voix"))
    }

    func testDisplayOrderCoversEveryTagOnce() {
        XCTAssertEqual(Set(FragmentTag.displayOrder), Set(FragmentTag.allCases))
        XCTAssertEqual(FragmentTag.displayOrder.count, FragmentTag.allCases.count)
    }

    // MARK: - FragmentFilter

    private func sample() -> (chars: [UUID], frags: [StubFragment]) {
        let a = UUID(); let b = UUID()
        let t0 = Date(timeIntervalSince1970: 1_000)
        let frags = [
            StubFragment(tag: .blessure, characterID: a, filedAt: t0.addingTimeInterval(40)),
            StubFragment(tag: .voix,     characterID: a, filedAt: t0.addingTimeInterval(30)),
            StubFragment(tag: .blessure, characterID: b, filedAt: t0.addingTimeInterval(20)),
            StubFragment(tag: .tic,      characterID: b, filedAt: t0.addingTimeInterval(10)),
        ]
        return ([a, b], frags)
    }

    func testFilterByCharacter() {
        let (chars, frags) = sample()
        let onlyA = FragmentFilter.apply(frags, character: chars[0], tag: nil)
        XCTAssertEqual(onlyA.count, 2)
        XCTAssertTrue(onlyA.allSatisfy { $0.characterID == chars[0] })
    }

    func testFilterByTag() {
        let (_, frags) = sample()
        let blessures = FragmentFilter.apply(frags, character: nil, tag: .blessure)
        XCTAssertEqual(blessures.count, 2)
        XCTAssertTrue(blessures.allSatisfy { $0.tag == .blessure })
    }

    func testFilterByCharacterAndTag() {
        let (chars, frags) = sample()
        let aBlessure = FragmentFilter.apply(frags, character: chars[0], tag: .blessure)
        XCTAssertEqual(aBlessure.count, 1)
        XCTAssertEqual(aBlessure.first?.characterID, chars[0])
        XCTAssertEqual(aBlessure.first?.tag, .blessure)
    }

    func testFilterReturnsNewestFirst() {
        let (_, frags) = sample()
        let all = FragmentFilter.apply(frags, character: nil, tag: nil)
        XCTAssertEqual(all.count, 4)
        for i in 1..<all.count {
            XCTAssertGreaterThanOrEqual(all[i-1].filedAt, all[i].filedAt,
                                        "Results must be sorted newest-first")
        }
    }

    func testNilSelectorsReturnEverything() {
        let (_, frags) = sample()
        XCTAssertEqual(FragmentFilter.apply(frags, character: nil, tag: nil).count, frags.count)
    }

    func testTieOnFiledAtBreaksDeterministicallyByDisplayOrder() {
        let t = Date(timeIntervalSince1970: 5_000)
        let id = UUID()
        // Same timestamp; .blessure precedes .tic in displayOrder, so it should sort first.
        let frags = [
            StubFragment(tag: .tic,      characterID: id, filedAt: t),
            StubFragment(tag: .blessure, characterID: id, filedAt: t),
        ]
        let sorted = FragmentFilter.apply(frags, character: nil, tag: nil)
        XCTAssertEqual(sorted.first?.tag, .blessure)
        XCTAssertEqual(sorted.last?.tag, .tic)
    }

    func testPresentTagsAreInDisplayOrderAndDeduplicated() {
        let (_, frags) = sample()
        let present = FragmentFilter.presentTags(in: frags)
        XCTAssertEqual(present, [.blessure, .voix, .tic],
                       "Present tags follow display order: blessure, voix, tic")
    }

    func testCountRespectsCharacterScope() {
        let (chars, frags) = sample()
        XCTAssertEqual(FragmentFilter.count(of: .blessure, in: frags, character: nil), 2)
        XCTAssertEqual(FragmentFilter.count(of: .blessure, in: frags, character: chars[0]), 1)
        XCTAssertEqual(FragmentFilter.count(of: .tic, in: frags, character: chars[0]), 0)
    }

    // MARK: - Fragment.quotable

    func testQuotableComposesCardText() {
        let f = Fragment(text: "J'ai jamais aimé personne avant elle.",
                         tag: .blessure, why: "Il avoue par la négative.", note: "Pour la scène du bar.")
        let out = f.quotable(characterName: "Gus")
        XCTAssertTrue(out.contains("« J'ai jamais aimé personne avant elle. »"))
        XCTAssertTrue(out.contains("— Gus"))
        XCTAssertTrue(out.contains(FragmentTag.blessure.label))
        XCTAssertTrue(out.contains("Il avoue par la négative."))
        XCTAssertTrue(out.contains("Pour la scène du bar."))
    }

    func testQuotableOmitsEmptyWhyAndNote() {
        let f = Fragment(text: "Bof.", tag: .voix)
        let out = f.quotable(characterName: "X")
        XCTAssertTrue(out.contains("« Bof. »"))
        XCTAssertTrue(out.contains("[\(FragmentTag.voix.label)]"))
        // No trailing note lines.
        XCTAssertEqual(out.components(separatedBy: "\n").count, 3)
    }

    func testFragmentTagAccessorFallsBackToVoixOnGarbage() {
        let f = Fragment(text: "…", tag: .desir)
        f.tagRaw = "totally-bogus"
        XCTAssertEqual(f.tag, .voix, "An unparseable stored tag falls back to .voix, never lost")
    }
}
