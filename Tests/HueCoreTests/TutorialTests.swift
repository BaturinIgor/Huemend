import XCTest
@testable import HueCore

final class TutorialTests: XCTestCase {
    func testHardStepsAdvanceByActions() {
        var t = TutorialState()
        XCTAssertEqual(t.step, .intro)
        t.finishIntro(skipped: true)
        XCTAssertTrue(t.skippedIntro)
        XCTAssertEqual(t.step, .tapGenerator)
        t.generatorTapped(); XCTAssertEqual(t.step, .tapAgain)
        t.generatorTapped(); XCTAssertEqual(t.step, .mergeTwo)
        XCTAssertNil(t.observe([.orderDelivered(id: 1)]), "заказ не засчитан, пока не было слияния")
        XCTAssertEqual(t.observe([.merged(cell: 0, result: Item("paint", 2))]), .deliverOrder)
        XCTAssertEqual(t.observe([.orderDelivered(id: 1)]), .watchWave)
        XCTAssertEqual(t.observe([.objectRestored(location: "square", object: "fountain")]), .openGift)
        XCTAssertEqual(t.observe([.giftOpened(cell: 3, items: [])]), .clearFog)
        XCTAssertEqual(t.observe([.fogCleared(cell: 5)]), .energyHint)
        for _ in 0..<13 { t.generatorTapped() }
        XCTAssertTrue(t.isDone)
    }

    func testSoftStepsSkipButHardDont() {
        var t = TutorialState()
        t.finishIntro()
        t.skipSoftStep()
        XCTAssertEqual(t.step, .tapGenerator, "жёсткий шаг не пропускается")
        t.step = .watchWave
        t.skipSoftStep()
        XCTAssertEqual(t.step, .openGift)
    }

    func testFeaturesIntroducedOnceByLevel() {
        var t = TutorialState()
        t.finishIntro()
        XCTAssertTrue(t.featuresToIntroduce(level: 5).isEmpty, "во время жёсткого обучения фичи молчат")
        t.step = .done
        XCTAssertEqual(Set(t.featuresToIntroduce(level: 3)), [.ice, .boxes, .combo, .bubble, .visitors, .storage])
        XCTAssertTrue(t.featuresToIntroduce(level: 3).isEmpty)
        XCTAssertTrue(t.featuresToIntroduce(level: 8).contains(.album))
    }

    func testEveryLineHasRuAndEn() {
        var keys = TutorialStep.allCases.map(\.line) + FeatureIntro.allCases.map(\.line)
        keys += Story.introPanels.map(\.line)
        for loc in Catalog.standard.locations.map(\.id) {
            let c = Story.chapterLines(loc)
            keys += [c.enter, c.clue, c.finale]
        }
        for k in keys {
            XCTAssertNotNil(StoryLines.ru[k], "нет ru: \(k)")
            XCTAssertNotNil(StoryLines.en[k], "нет en: \(k)")
        }
        XCTAssertEqual(Set(StoryLines.ru.keys), Set(StoryLines.en.keys))
    }

    func testStoryClueAtHalf() {
        XCTAssertTrue(Story.clueDue(restored: 4, total: 8))
        XCTAssertFalse(Story.clueDue(restored: 3, total: 8))
    }
}

final class AlmostOfferTests: XCTestCase {
    func testChapterAlmostWhenTwoObjectsLeftAndStarsShort() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.locationIndex = 1 }
        let loc = g.currentLocation!
        let done = loc.objects.dropLast(2).map { "\(loc.id)/\($0.id)" }
        g.testMutate { $0.restored = Array(done); $0.stars = 0 }
        XCTAssertTrue(g.offers().contains { $0.reason == .chapterAlmost && $0.productId == "chapter_push" })
        g.markOfferShown(.chapterAlmost)
        XCTAssertFalse(g.offers().contains { $0.reason == .chapterAlmost }, "кулдаун")
        g.testMutate { $0.stars = 1000 }
        clock.advance(7 * 3600)
        XCTAssertFalse(g.offers().contains { $0.reason == .chapterAlmost }, "звёзд хватает, не предлагаем")
    }

    func testChapterPushGivesStars() {
        let clock = Clock()
        let g = makeGame(clock)
        let before = g.state.stars
        XCTAssertTrue(g.grantPurchase("chapter_push", transactionId: "t1"))
        XCTAssertEqual(g.state.stars, before + 40)
    }

    func testLevelAlmostOnlyWithNoEnergy() {
        let clock = Clock()
        let g = makeGame(clock)
        let need = g.balance.xpToNext(level: g.state.level)
        g.testMutate { $0.xp = need - 1; $0.energy = 0; $0.energyUpdatedAt = clock.t; $0.locationIndex = 1 }
        XCTAssertTrue(g.offers().contains { $0.reason == .levelAlmost })
        g.testMutate { $0.xp = 0 }
        XCTAssertFalse(g.offers().contains { $0.reason == .levelAlmost })
    }
}
