import XCTest
@testable import HueCore

final class AlbumTests: XCTestCase {
    func freshGame(_ clock: Clock) -> Game {
        let g = makeGame(clock)
        g.update()
        return g
    }

    func testStructure() {
        XCTAssertEqual(Album.allCards.count, 108)
        XCTAssertEqual(Album.allCards.filter { $0.stars == 5 }.count, 10)
        XCTAssertEqual(Album.starsBySet.last!.filter { $0 == 5 }.count, 2)
        XCTAssertEqual(Album.starsBySet.joined().filter { $0 == 5 }.count, 10)
        XCTAssertTrue(Album.starsBySet.allSatisfy { $0.count == Album.cardsPerSet })
        XCTAssertTrue(Album.starsBySet[0...2].allSatisfy { !$0.contains(5) })
    }

    func testPackSizesAndGuarantee() {
        let clock = Clock()
        let g = freshGame(clock)
        for kind in PackKind.allCases {
            g.givePack(kind)
            let drops = g.openPack(kind)
            XCTAssertEqual(drops.count, kind.size)
            if let min = kind.guaranteedStars { XCTAssertGreaterThanOrEqual(drops[0].stars, min) }
        }
        XCTAssertTrue(g.openPack(.copper).isEmpty, "без конверта ничего не открывается")
    }

    func testCopperAndSilverNeverGold() {
        let clock = Clock()
        let g = freshGame(clock)
        g.testMutate { $0.packs = ["copper": 200, "silver": 200] }
        var stars: [Int] = []
        for _ in 0..<200 {
            stars += g.openPack(.copper).map(\.stars)
            stars += g.openPack(.silver).map(\.stars)
        }
        XCTAssertFalse(stars.contains(5))
    }

    func testDuplicatesGiveDupeStars() {
        let clock = Clock()
        let g = freshGame(clock)
        g.testMutate { s in for c in Album.allCards { s.cards[c.id] = 1 }; s.setsClaimed = Array(0..<12); s.albumClaimed = true }
        g.givePack(.copper)
        let drops = g.openPack(.copper)
        XCTAssertTrue(drops.allSatisfy { !$0.isNew })
        XCTAssertEqual(g.state.dupeStars, drops.map(\.stars).reduce(0, +))
    }

    func testPityGivesNewCard() {
        let clock = Clock()
        let g = freshGame(clock)
        g.testMutate { s in
            for c in Album.allCards.prefix(60) { s.cards[c.id] = 1 }
            s.packsSinceNew = Album.pity - 1
        }
        g.givePack(.copper)
        XCTAssertTrue(g.openPack(.copper).contains { $0.isNew })
        XCTAssertEqual(g.state.packsSinceNew, 0)
    }

    func testSetRewardAndJoker() {
        let clock = Clock()
        let g = freshGame(clock)
        g.testMutate { s in for c in 0..<8 { s.cards[Album.cardId(set: 3, card: c)] = 1 } }
        // a missing golden card can be filled by a joker too
        XCTAssertEqual(g.setsOneAway, [3])
        g.testMutate { s in
            s.cards[Album.cardId(set: 3, card: 8)] = 1
            s.cards[Album.cardId(set: 3, card: 7)] = nil
        }
        XCTAssertEqual(g.setsOneAway, [3])
        g.testMutate { $0.locationIndex = 1 }
        XCTAssertEqual(g.offers().first { $0.reason == .albumOneAway }?.productId, "joker")
        g.grantPurchase("joker", transactionId: "j")
        XCTAssertEqual(g.state.jokers, 1)
        let energy = g.state.energy
        XCTAssertTrue(g.useJoker(card: Album.cardId(set: 3, card: 7)))
        XCTAssertTrue(g.state.setsClaimed.contains(3))
        XCTAssertGreaterThanOrEqual(g.state.energy, energy + Album.setReward(3).energy)
        XCTAssertEqual(g.state.packs["silver"], 2, "сереб. из джокер-набора + награда набора")
    }

    func testGoldPityAndJokersSurviveMonth() {
        let clock = Clock()
        let g = freshGame(clock)
        _ = g.openPack(.copper)  // sets the album month
        g.givePack(.diamond, count: 2)
        let a = g.openPack(.diamond), b = g.openPack(.diamond)
        XCTAssertTrue((a + b).contains { $0.stars == 5 }, "a diamond pack pity gives a gold within 2 packs")
        XCTAssertTrue((a + b).filter { $0.stars == 5 }.allSatisfy { $0.isNew || g.state.cards.filter { Album.stars(of: $0.key) == 5 }.count >= 10 })
        g.testMutate { s in s.jokers = 2 }
        clock.advance(40 * 86400)
        g.givePack(.copper)
        XCTAssertEqual(g.state.jokers, 2, "paid jokers are kept across months")
    }

    func testFullAlbumReward() {
        let clock = Clock()
        let g = freshGame(clock)
        g.testMutate { s in for c in Album.allCards { s.cards[c.id] = 1 } }
        let energy = g.state.energy
        g.checkAlbumRewards()
        XCTAssertTrue(g.state.albumClaimed)
        XCTAssertTrue(g.events.contains(.albumCompleted))
        XCTAssertGreaterThanOrEqual(g.state.energy, energy + Album.albumEnergy)
    }

    func testDupesForEnergy() {
        let clock = Clock()
        let g = freshGame(clock)
        g.testMutate { $0.dupeStars = 70 }
        let e = g.state.energy
        XCTAssertTrue(g.exchangeDupesForEnergy(1))
        XCTAssertEqual(g.state.dupeStars, 10)
        XCTAssertEqual(g.state.energy, e + Album.dupeEnergy[1].energy)
        XCTAssertFalse(g.exchangeDupesForEnergy(0))
    }

    func testRewardsGrow() {
        XCTAssertLessThan(Album.setReward(0).energy, Album.setReward(11).energy)
        XCTAssertEqual(Album.setReward(11).pack, .diamond)
    }

    func testDupeShop() {
        let clock = Clock()
        let g = freshGame(clock)
        XCTAssertFalse(g.buyPackWithDupes(.gold))
        g.testMutate { $0.dupeStars = 130 }
        XCTAssertTrue(g.buyPackWithDupes(.gold))
        XCTAssertEqual(g.state.dupeStars, 10)
        XCTAssertEqual(g.state.packs["gold"], 1)
    }

    func testNewMonthResetsAndConvertsDupes() {
        let clock = Clock()
        let g = freshGame(clock)
        g.testMutate { $0.cards["s0c0"] = 3; $0.dupeStars = 200; $0.energy = 0; $0.energyUpdatedAt = clock.t }
        clock.advance(32 * 86400)
        g.update()
        XCTAssertTrue(g.state.cards.isEmpty)
        XCTAssertEqual(g.state.dupeStars, 0)
        XCTAssertGreaterThanOrEqual(g.state.energy, 200)
    }

    func testFirstAlbumStartedLateInAMonthLastsThroughTheNext() {
        let clock = Clock()
        clock.t = Date(timeIntervalSince1970: 1_798_113_600)   // 2026-12-24 12:00 UTC
        let g = makeGame(clock)
        g.refreshAlbum()
        g.testMutate { $0.cards["s0c0"] = 1 }
        XCTAssertEqual(g.state.albumMonth, g.albumMonth + 1)
        XCTAssertEqual(g.albumDaysLeft, 7 + 31)
        XCTAssertFalse(g.isAlbumFinal)
        clock.t = Date(timeIntervalSince1970: 1_799_150_400)   // 2027-01-05: still the same album
        g.update()
        g.refreshAlbum()
        XCTAssertEqual(g.state.cards["s0c0"], 1)
        XCTAssertEqual(g.albumDaysLeft, 26)
        clock.t = Date(timeIntervalSince1970: 1_801_569_600)   // 2027-02-02: a new album
        g.update()
        g.refreshAlbum()
        XCTAssertTrue(g.state.cards.isEmpty)
        // a clock moved back never wipes it
        g.testMutate { $0.cards["s0c0"] = 1 }
        clock.t = Date(timeIntervalSince1970: 1_799_150_400)
        g.update()
        g.refreshAlbum()
        XCTAssertEqual(g.state.cards["s0c0"], 1)
    }

    func testBigOrderGivesSilverPack() {
        let clock = Clock()
        let g = freshGame(clock)
        let order = Order(id: 77, villager: "bun", needs: [Item("paint", 1)], coins: 1, stars: 1, xp: 0, bigOfDay: true)
        g.testMutate { $0.orders = [order] }
        g.testSet(0, .item(Item("paint", 1)))
        g.deliver(orderId: 77)
        XCTAssertEqual(g.state.packs["silver"], 1)
    }

    func testOrderPaysEveryShownReward() {
        let clock = Clock()
        let g = freshGame(clock)
        var order = Order(id: 78, villager: "bun", needs: [Item("paint", 1)], coins: 1, stars: 1, xp: 0)
        order.extras = [.energy(10), .gems(2), .pack(.gold)]
        g.testMutate { $0.orders = [order]; $0.energy = 0; $0.energyUpdatedAt = clock.t; $0.gems = 0 }
        g.testSet(0, .item(Item("paint", 1)))
        XCTAssertTrue(g.deliver(orderId: 78))
        XCTAssertEqual(g.state.energy, 10)
        XCTAssertEqual(g.state.gems, 2)
        XCTAssertEqual(g.state.packs["gold"], 1)
    }

    func testStarsBecomeCoinsAfterTheValleyIsDone() {
        let clock = Clock()
        let g = freshGame(clock)
        let last = g.catalog.locations.count - 1
        let loc = g.catalog.locations[last]
        g.testMutate { st in
            st.locationIndex = last
            st.restored = loc.objects.map { "\(loc.id)/\($0.id)" }
        }
        XCTAssertTrue(g.valleyFinished)
        // the golden lap keeps stars for gilding; they turn into coins only when all is gilded
        g.testMutate { st in st.gilded = g.catalog.locations.flatMap { l in l.objects.map { "\(l.id)/\($0.id)" } } }
        XCTAssertTrue(g.goldenFinished)
        let order = Order(id: 79, villager: "bun", needs: [Item("paint", 1)], coins: 0, stars: 3, xp: 0)
        g.testMutate { $0.orders = [order]; $0.coins = 0; $0.stars = 0 }
        g.testSet(0, .item(Item("paint", 1)))
        XCTAssertTrue(g.deliver(orderId: 79))
        XCTAssertEqual(g.state.stars, 0)
        XCTAssertGreaterThanOrEqual(g.state.coins, 3 * g.balance.finishedStarCoins)
    }

    func testMonthMath() {
        // 2027-01-30 12:00 UTC: январь, 1 день до конца
        let d = Date(timeIntervalSince1970: 1_801_310_400)
        let m = Album.month(d)
        XCTAssertEqual(m.index, 2027 * 12)
        XCTAssertEqual(m.daysLeft, 1)
    }
}
