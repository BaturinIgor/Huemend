import XCTest
@testable import HueCore

final class Clock {
    var t = Date(timeIntervalSince1970: 1_800_000_000)
    func advance(_ s: TimeInterval) { t = t.addingTimeInterval(s) }
}

func makeGame(_ clock: Clock, balance: Balance = Balance(), clear: Bool = true) -> Game {
    var b = balance
    // сюрпризы не мешают тестам, если тест их не ждет
    if b.pinataInterval == Balance().pinataInterval { b.pinataInterval = 1_000_000 }
    if b.visitorInterval == Balance().visitorInterval { b.visitorInterval = 1_000_000 }
    if b.breezeFill == Balance().breezeFill { b.breezeFill = 0 }
    let g = Game(balance: b, seed: 42, now: { clock.t })
    g.testMutate { $0.nextPinataAt = clock.t.addingTimeInterval(b.pinataInterval); $0.nextVisitorAt = clock.t.addingTimeInterval(b.visitorInterval) }
    if clear { g.testClearBoard() }
    return g
}

final class BoardTests: XCTestCase {
    func testNewGameHasGeneratorsItemsAndFog() {
        let clock = Clock()
        let g = makeGame(clock, clear: false)
        let gens = g.state.cells.compactMap { p -> Generator? in if case .generator(let x)? = p { return x }; return nil }
        XCTAssertEqual(Set(gens.map(\.chain)), ["paint", "flower"])
        XCTAssertTrue(g.state.cells.contains { if case .fog? = $0 { return true }; return false })
        // full from the first second: 2 starter pieces + 12 single goals, and still no ready pair
        let items = g.state.cells.compactMap { $0?.item }
        XCTAssertEqual(items.count, 14)
        XCTAssertEqual(Set(items.map(\.key)).count, items.count)
        // every locked cell shows something real inside
        XCTAssertTrue(g.state.cells.allSatisfy { if case .fog(_, nil)? = $0 { return false }; return true })
        XCTAssertEqual(g.state.orders.count, min(Balance().orderSlots, 3)) // one card per villager: 3 in the square
    }

    func testBoxesOpenByLevelNotByMerges() {
        let clock = Clock()
        let g = makeGame(clock)
        // a box in row 1 (opens at level 10) with a pair right under it in row 2
        g.testSet(8, .fog(layers: 2, hidden: .gift(0)))
        g.testSet(15, .item(Item("paint", 1)))
        g.testSet(16, .item(Item("paint", 1)))
        XCTAssertEqual(g.boxLevel(8), 10)
        XCTAssertTrue(g.move(from: 16, to: 15))
        if case .fog(2, _)? = g.state.cells[8] {} else { XCTFail("box must stay closed below its level") }
        // reaching the level turns the box into ice, one merge next to it frees it
        g.testMutate { $0.level = 9; $0.xp = 0 }
        g.addXP(10 * 9 * 9)
        XCTAssertEqual(g.state.level, 10)
        XCTAssertNil(g.boxLevel(8))
        if case .fog(1, _)? = g.state.cells[8] {} else { XCTFail("box must turn into ice at its level") }
    }

    func testBubbleBuysCopyOrPops() {
        let clock = Clock()
        var b = Balance(); b.bubbleChance = 1; b.luckyChance = 0
        let g = makeGame(clock, balance: b)
        g.testMutate { $0.level = 5; $0.gems = 100 }
        g.testSet(30, .item(Item("paint", 2)))
        g.testSet(31, .item(Item("paint", 2)))
        XCTAssertTrue(g.move(from: 31, to: 30))
        guard let k = g.state.cells.firstIndex(where: { if case .bubble? = $0 { return true }; return false }) else {
            return XCTFail("a bubble must float up")
        }
        XCTAssertTrue(g.tap(at: k))
        XCTAssertEqual(g.piece(at: k), .item(Item("paint", 3)))
        XCTAssertEqual(g.state.gems, 100 - Game.bubblePrice(Item("paint", 3)))
        // a second one is left alone and pops after its minute
        g.testSet(31, .item(Item("paint", 2)))
        g.testSet(32, .item(Item("paint", 2)))
        g.move(from: 32, to: 31)
        clock.advance(b.bubbleLife + 1)
        g.tick()
        XCTAssertFalse(g.state.cells.contains { if case .bubble? = $0 { return true }; return false })
    }

    func testBoostCostsMoreEnergyAndLiftsTier() {
        let clock = Clock()
        var b = Balance(); b.giftDropChance = 0; b.generatorUpgradeChance = 0
        let g = makeGame(clock, balance: b)
        g.testSet(60, .generator(Generator("paint", 0)))
        g.testMutate { $0.level = 16; $0.energy = 50; $0.energyUpdatedAt = clock.t }
        XCTAssertEqual(g.boostOptions, [1, 2, 4])
        g.testMutate { $0.spawnBoost = 4 }
        XCTAssertTrue(g.tap(at: 60))
        XCTAssertEqual(g.state.energy, 46)
        XCTAssertEqual(g.state.cells.compactMap { $0?.item }.first?.tier, 2)
    }

    func testMarathonPaysStepsBySpentEnergy() {
        let clock = Clock()
        var b = Balance(); b.giftDropChance = 0
        let g = makeGame(clock, balance: b)
        g.testSet(60, .generator(Generator("paint", 0)))
        g.testMutate { $0.level = 9; $0.energy = 100; $0.energyUpdatedAt = clock.t; $0.gems = 0 }
        g.tick()
        // the window waits for the first paid tap of the day
        XCTAssertFalse(g.isMarathon)
        XCTAssertTrue(g.marathonWaiting)
        XCTAssertTrue(g.tap(at: 60))
        XCTAssertTrue(g.isMarathon)
        XCTAssertFalse(g.marathonWaiting)
        XCTAssertEqual(g.state.marathonSpent, 1)
        g.marathonSpend(260)
        XCTAssertEqual(g.state.marathonPaid, 2)
        XCTAssertEqual(g.state.gems, 5)
        // the window closes: spending no longer counts
        clock.advance(b.marathonLength + 1)
        g.marathonSpend(1000)
        XCTAssertEqual(g.state.marathonPaid, 2)
    }

    func testBreezeRefillsAnEmptyBoardWithinADailyCap() {
        let clock = Clock()
        var b = Balance(); b.breezeFill = 0.41; b.breezeDaily = 3
        let g = makeGame(clock, balance: b)
        g.testMutate { $0.level = 5 }
        let before = g.state.cells.compactMap { $0?.item }.count
        g.tick()
        XCTAssertEqual(g.state.cells.compactMap { $0?.item }.count, before + 1)
        g.tick()   // not again within 8 s
        XCTAssertEqual(g.state.cells.compactMap { $0?.item }.count, before + 1)
        for _ in 0..<5 { clock.advance(9); g.tick() }
        XCTAssertEqual(g.state.cells.compactMap { $0?.item }.count, before + 3)   // cap
    }

    func testCalendarOneGiftADayAndNoResetOnAMissedDay() {
        let clock = Clock()
        let g = makeGame(clock)
        XCTAssertFalse(g.calendarReady)              // level 1: not yet
        g.testMutate { $0.level = 2 }
        XCTAssertTrue(g.calendarReady)
        let e = g.state.energy
        XCTAssertTrue(g.claimCalendar())
        XCTAssertEqual(g.state.energy, e + 30)
        XCTAssertFalse(g.claimCalendar())            // once a day
        clock.advance(3 * 86400)                     // missed two days
        XCTAssertTrue(g.claimCalendar())
        XCTAssertEqual(g.calendarIndex, 2)           // went on to day 2, no reset
        g.testMutate { $0.calendarStep = 6 }
        clock.advance(86400)
        XCTAssertTrue(g.claimCalendar())             // the big day 7
        XCTAssertEqual(g.calendarIndex, 0)           // a new week starts
    }

    func testLadderAlternatesFreeAndPaidInOrder() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.level = 6; $0.gems = 0 }
        g.tick()
        XCTAssertTrue(g.claimLadderFree())          // step 0 free
        XCTAssertFalse(g.claimLadderFree())         // step 1 is paid
        XCTAssertTrue(g.grantPurchase("ladder_1", transactionId: "t1"))
        XCTAssertEqual(g.state.ladderStep, 2)
        XCTAssertEqual(g.state.gems, 60)
        XCTAssertTrue(g.claimLadderFree())          // step 2 free again
        // a new period resets the ladder
        clock.advance(Double(Game.ladderPeriodDays) * 86400)
        g.tick()
        XCTAssertEqual(g.state.ladderStep, 0)
    }

    func testOnePlusOneGivesFreeCopyNextDay() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.gems = 0 }
        XCTAssertTrue(g.grantPurchase("one_plus", transactionId: "a"))
        XCTAssertEqual(g.state.gems, 120)
        XCTAssertFalse(g.claimOnePlusFree())
        clock.advance(86400)
        XCTAssertTrue(g.claimOnePlusFree())
        XCTAssertEqual(g.state.gems, 240)
        XCTAssertFalse(g.claimOnePlusFree())
    }

    func testGrowingRewardWithin24h() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.gems = 0; $0.firstPurchaseDone = true }
        g.grantPurchase("gems_1", transactionId: "1")   // 80
        g.grantPurchase("gems_1", transactionId: "2")   // 80 + 10%
        g.grantPurchase("gems_1", transactionId: "3")   // 80 + 25%
        XCTAssertEqual(g.state.gems, 80 + 88 + 100)
        clock.advance(86401)
        XCTAssertEqual(g.buyChainNextBonus, 0)
    }

    func testSpawnCostsEnergyAndPlacesItem() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(60, .generator(Generator("paint", 0)))
        let before = g.state.energy
        XCTAssertTrue(g.tap(at: 60))
        XCTAssertEqual(g.state.energy, before - 1)
        XCTAssertEqual(g.state.cells.compactMap { $0 }.count, 2)
    }

    func testNoEnergyNoSpawn() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(60, .generator(Generator("paint", 0)))
        g.testMutate { $0.energy = 0; $0.energyUpdatedAt = clock.t }
        XCTAssertFalse(g.tap(at: 60))
    }

    func testMergeTwo() {
        let clock = Clock()
        var b = Balance(); b.luckyChance = 0
        let g = makeGame(clock, balance: b)
        g.testSet(0, .item(Item("paint", 0)))
        g.testSet(1, .item(Item("paint", 0)))
        XCTAssertTrue(g.move(from: 0, to: 1))
        XCTAssertNil(g.piece(at: 0))
        XCTAssertEqual(g.piece(at: 1)?.item, Item("paint", 1))
        XCTAssertTrue(g.state.discovered.contains("paint#1"))
    }

    func testLuckyMergeSkipsTier() {
        let clock = Clock()
        var b = Balance(); b.luckyChance = 1
        let g = makeGame(clock, balance: b)
        g.testSet(0, .item(Item("paint", 0)))
        g.testSet(1, .item(Item("paint", 0)))
        g.move(from: 0, to: 1)
        XCTAssertEqual(g.piece(at: 1)?.item, Item("paint", 2))
        XCTAssertTrue(g.events.contains(.lucky(cell: 1, result: Item("paint", 2))))
    }

    func testLuckyMergeIsForSmallPiecesOnly() {
        let clock = Clock()
        var b = Balance(); b.luckyChance = 1
        let g = makeGame(clock, balance: b)
        // the ordinary result (tier 5) is above the cap: no jump, however lucky
        let t = b.luckyMaxTier
        g.testSet(0, .item(Item("paint", t)))
        g.testSet(1, .item(Item("paint", t)))
        g.move(from: 0, to: 1)
        XCTAssertEqual(g.piece(at: 1)?.item, Item("paint", t + 1))
        // one tier lower the jump still happens
        g.testSet(2, .item(Item("paint", t - 1)))
        g.testSet(3, .item(Item("paint", t - 1)))
        g.move(from: 2, to: 3)
        XCTAssertEqual(g.piece(at: 3)?.item, Item("paint", t + 1))
    }

    func testEveryNextRushOfTheDayTakesLonger() {
        let clock = Clock()
        var b = Balance(); b.luckyChance = 0; b.comboPerMerge = 0.7; b.comboChainBonus = 0; b.frenzyFatigue = 1; b.frenzyDuration = 5
        let g = makeGame(clock, balance: b)
        func mergesToRush() -> Int {
            var n = 0
            while !g.isFrenzy, n < 50 {
                g.testSet(20, .item(Item("paint", 0)))
                g.testSet(21, .item(Item("paint", 0)))
                g.move(from: 20, to: 21)
                g.testSet(21, nil)
                clock.advance(1)
                n += 1
            }
            clock.advance(b.frenzyDuration + 1)
            return n
        }
        // 0.7 a merge, then 0.35, then 0.233
        XCTAssertEqual(mergesToRush(), 2)
        XCTAssertEqual(mergesToRush(), 3)
        XCTAssertEqual(mergesToRush(), 5)
        // a new day starts fresh
        clock.advance(86400)
        XCTAssertEqual(mergesToRush(), 2)
    }

    func testMergeFiveGivesThree() {
        let clock = Clock()
        let g = makeGame(clock)
        // группа из 4 в ряд + пятый перетаскивается
        for c in 0..<4 { g.testSet(c, .item(Item("flower", 1))) }
        g.testSet(30, .item(Item("flower", 1)))
        XCTAssertTrue(g.move(from: 30, to: 0))
        let results = g.state.cells.compactMap { $0?.item }
        // five in → three out: better than two ordinary pairs (two out + one left)
        XCTAssertEqual(results, [Item("flower", 2), Item("flower", 2), Item("flower", 2)])
    }

    func testDifferentItemsSwap() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .item(Item("paint", 0)))
        g.testSet(1, .item(Item("flower", 0)))
        XCTAssertTrue(g.move(from: 0, to: 1))
        XCTAssertEqual(g.piece(at: 0)?.item, Item("flower", 0))
    }

    func testGeneratorsMerge() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .generator(Generator("paint", 0)))
        g.testSet(1, .generator(Generator("paint", 0)))
        g.move(from: 0, to: 1)
        XCTAssertEqual(g.piece(at: 1), .generator(Generator("paint", 1)))
    }

    func testLevelFourGivesSecondGenerator() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .generator(Generator("paint", 0)))
        g.testMutate { $0.level = 3; $0.xp = 0 }
        g.addXP(Balance().xpToNext(level: 3))
        XCTAssertEqual(g.state.level, 4)
        let paints = g.state.cells.filter { $0 == .generator(Generator("paint", 0)) }.count
        XCTAssertEqual(paints, 2)
    }

    func testSellCanBeUndone() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(3, .item(Item("paint", 3)))
        let coins = g.state.coins
        let v = g.sell(at: 3)
        XCTAssertEqual(g.state.coins, coins + v)
        XCTAssertTrue(g.unsell(at: 3, item: Item("paint", 3)))
        XCTAssertEqual(g.state.coins, coins)
        XCTAssertEqual(g.piece(at: 3), .item(Item("paint", 3)))
        XCTAssertFalse(g.unsell(at: 3, item: Item("paint", 3)))
    }

    func testFogThinsAndClears() {
        let clock = Clock()
        var b = Balance(); b.luckyChance = 0
        let g = makeGame(clock, balance: b)
        // row 4 has no level gate: a 2-layer lock thins by merges next to it
        g.testSet(28, .fog(layers: 2, hidden: .gift(0)))
        g.testSet(35, .item(Item("paint", 0)))
        g.testSet(42, .item(Item("paint", 0)))
        g.move(from: 42, to: 35)
        XCTAssertEqual(g.piece(at: 28), .fog(layers: 1, hidden: .gift(0)))
        g.testSet(42, .item(Item("paint", 1)))
        g.move(from: 42, to: 35)
        XCTAssertEqual(g.piece(at: 28), .gift(0))
    }

    func testGiftMergesAndOpens() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .gift(0))
        g.testSet(1, .gift(0))
        g.move(from: 0, to: 1)
        XCTAssertEqual(g.piece(at: 1), .gift(1))
        XCTAssertTrue(g.tap(at: 1))
        XCTAssertEqual(g.state.cells.compactMap { $0?.item }.count, 3)
    }

    func testPinataArrivesAndBursts() {
        let clock = Clock()
        var b = Balance(); b.pinataInterval = 60; b.luckyChance = 0
        let g = makeGame(clock, balance: b)
        clock.advance(61)
        let ev = g.update()
        guard case .pinataArrived(let cell)? = ev.first(where: { if case .pinataArrived = $0 { return true }; return false }) else {
            return XCTFail("нет пиньяты")
        }
        g.testClearBoard()
        g.testSet(cell, .pinata(hits: 1))
        let n = g.neighbors(of: cell)[0]
        let far = g.state.cells.indices.first { g.distance($0, cell) > 4 && $0 != n }!
        g.testSet(n, .item(Item("paint", 0)))
        g.testSet(far, .item(Item("paint", 0)))
        g.move(from: far, to: n)
        XCTAssertTrue(g.events.contains { if case .pinataBurst = $0 { return true }; return false })
        XCTAssertTrue(g.state.cells.contains { $0 == .gift(1) })
    }

    func testVisitorFed() {
        let clock = Clock()
        let g = makeGame(clock)
        let wish = Item("paint", 2)
        g.testSet(10, .visitor(Visitor(kind: "hedgehog", wants: wish, leavesAt: clock.t.addingTimeInterval(100))))
        g.testSet(11, .item(wish))
        let gems = g.state.gems
        XCTAssertTrue(g.move(from: 11, to: 10))
        XCTAssertEqual(g.state.gems, gems + Balance().visitorGems)
        XCTAssertNil(g.piece(at: 11))
    }

    func testVisitorLeaves() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(10, .visitor(Visitor(kind: "frog", wants: Item("paint", 1), leavesAt: clock.t.addingTimeInterval(5))))
        clock.advance(6)
        g.update()
        XCTAssertNil(g.piece(at: 10))
    }

    func testComboStartsFrenzyAndFrenzyIsFree() {
        let clock = Clock()
        var b = Balance(); b.luckyChance = 0; b.comboPerMerge = 0.3; b.comboChainBonus = 0.1
        let g = makeGame(clock, balance: b)
        for k in 0..<3 {
            g.testSet(20 + k * 2, .item(Item("paint", 0)))
            g.testSet(21 + k * 2, .item(Item("paint", 0)))
            g.move(from: 20 + k * 2, to: 21 + k * 2)
            clock.advance(1)
        }
        XCTAssertTrue(g.isFrenzy)
        g.testSet(60, .generator(Generator("paint", 0)))
        let e = g.state.energy
        g.tap(at: 60)
        XCTAssertEqual(g.state.energy, e)
        XCTAssertEqual(g.events.filter { if case .spawned = $0 { return true }; if case .giftDropped = $0 { return true }; return false }.count, 2)
    }

    func testGraceRegenIsFast() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.energy = 0; $0.energyUpdatedAt = clock.t }
        clock.advance(Balance().graceRegen * 10)
        g.refreshEnergy()
        XCTAssertEqual(g.state.energy, 10)
        clock.advance(Balance().graceDuration)
        g.testMutate { $0.energy = 0; $0.energyUpdatedAt = clock.t }
        clock.advance(Balance().graceRegen * 10)
        g.refreshEnergy()
        XCTAssertEqual(g.state.energy, Int(Balance().graceRegen * 10 / Balance().energyRegen))
    }

    func testSaveRoundTrip() throws {
        let clock = Clock()
        let g = makeGame(clock, clear: false)
        g.testSet(0, .visitor(Visitor(kind: "duck", wants: Item("flower", 1), leavesAt: clock.t)))
        let data = try g.state.encoded()
        XCTAssertEqual(try GameState.decoded(data), g.state)
    }
}

final class MetaTests: XCTestCase {
    func testDeliverOrderGivesRewardsAndRefills() {
        let clock = Clock()
        let g = makeGame(clock)
        let order = g.state.orders[0]
        for (i, need) in order.needs.enumerated() { g.testSet(i, .item(need)) }
        XCTAssertTrue(g.canDeliver(order))
        XCTAssertTrue(g.deliver(orderId: order.id))
        XCTAssertEqual(g.state.stars, order.stars)
        XCTAssertEqual(g.state.coins, Balance().startCoins + order.coins)
        XCTAssertEqual(g.state.piggyGems, Shop.piggyPerOrder)
        XCTAssertEqual(g.state.orders.count, min(Balance().orderSlots, 3))
        XCTAssertFalse(g.state.orders.contains { $0.id == order.id })
    }

    func testAlmostDone() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.orders = [Order(id: 99, villager: "mira", needs: [Item("paint", 1), Item("flower", 1)], coins: 1, stars: 1, xp: 1)] }
        g.testSet(0, .item(Item("paint", 1)))
        XCTAssertEqual(g.almostDoneOrders.map(\.id), [99])
        XCTAssertEqual(g.missing(for: g.state.orders[0]), [Item("flower", 1)])
    }

    func testLevelUpRefillsEnergy() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.energy = 0; $0.energyUpdatedAt = clock.t }
        g.addXP(Balance().xpToNext(level: 1))
        XCTAssertEqual(g.state.level, 2)
        XCTAssertGreaterThanOrEqual(g.state.energy, Balance().levelUpEnergy)
    }

    func testRestoreLocationUnlocksNext() {
        let clock = Clock()
        let g = makeGame(clock)
        let loc = g.catalog.locations[0]
        g.testMutate { $0.stars = 1000 }
        for obj in loc.objects { XCTAssertTrue(g.restore(object: obj.id)) }
        XCTAssertEqual(g.colorProgress(loc.id), 1)
        XCTAssertEqual(g.state.locationIndex, 1)
        XCTAssertTrue(g.state.unlockedChains.contains("bake"))
        XCTAssertTrue(g.state.cells.contains { $0 == .generator(Generator("bake", 0)) })
    }

    func testRestoreNeedsStars() {
        let clock = Clock()
        let g = makeGame(clock)
        XCTAssertFalse(g.restore(object: "lamp"))
    }

    func testChainCompleteReward() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { s in s.discovered = (0..<10).map { Item("paint", $0).key } }
        XCTAssertTrue(g.isChainComplete("paint"))
        let gems = g.state.gems
        XCTAssertTrue(g.claimChainReward("paint"))
        XCTAssertFalse(g.claimChainReward("paint"))
        XCTAssertEqual(g.state.gems, gems + 50)
    }
}

final class ShopTests: XCTestCase {
    func testFirstGemPackDoubled() {
        let clock = Clock()
        let g = makeGame(clock)
        let gems = g.state.gems
        XCTAssertTrue(g.grantPurchase("gems_2", transactionId: "t1"))
        XCTAssertEqual(g.state.gems, gems + 1100)
        XCTAssertTrue(g.grantPurchase("gems_2", transactionId: "t2"))
        XCTAssertEqual(g.state.gems, gems + 1100 + 605)   // second buy within 24 h: +10%
    }

    func testSameTransactionOnce() {
        let clock = Clock()
        let g = makeGame(clock)
        XCTAssertTrue(g.grantPurchase("lucky", transactionId: "x"))
        XCTAssertFalse(g.grantPurchase("lucky", transactionId: "x"))
        XCTAssertTrue(g.isLuckyBoost)
    }

    func testStarterOnce() {
        let clock = Clock()
        let g = makeGame(clock)
        XCTAssertTrue(g.grantPurchase("starter", transactionId: "a"))
        let gems = g.state.gems
        // a second buy of a one-time offer pays gems instead of the offer again (never lose the money)
        XCTAssertTrue(g.grantPurchase("starter", transactionId: "b"))
        XCTAssertGreaterThanOrEqual(g.state.gems, gems + 150)
        XCTAssertFalse(g.grantPurchase("starter", transactionId: "b"))
        XCTAssertTrue(g.state.cells.contains { $0 == .gift(3) })
    }

    func testPiggyBreak() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.piggyGems = 250 }
        let gems = g.state.gems
        g.grantPurchase("piggy", transactionId: "p")
        XCTAssertEqual(g.state.gems, gems + 250)
        XCTAssertEqual(g.state.piggyGems, 0)
    }

    func testRescueOfferWhenOutOfEnergyAndAlmostDone() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate {
            $0.energy = 0
            $0.energyUpdatedAt = clock.t
            $0.locationIndex = 1
            $0.orders = [Order(id: 5, villager: "mira", needs: [Item("paint", 1), Item("paint", 2)], coins: 1, stars: 1, xp: 1)]
        }
        g.testSet(0, .item(Item("paint", 1)))
        XCTAssertEqual(g.offers().first?.reason, .rescue)
        g.markOfferShown(.rescue)
        XCTAssertFalse(g.offers().contains { $0.reason == .rescue })
    }

    func testNoPaidOfferBeforeChapterOneFinale() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate {
            $0.energy = 0
            $0.energyUpdatedAt = clock.t
            $0.orders = [Order(id: 5, villager: "mira", needs: [Item("paint", 1), Item("paint", 2)], coins: 1, stars: 1, xp: 1)]
        }
        g.testSet(0, .item(Item("paint", 1)))
        XCTAssertFalse(g.offers().contains { $0.productId != nil })
    }

    func testPassPremiumRetroactive() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.passPoints = 50 }
        XCTAssertEqual(g.passTier, 5)
        XCTAssertEqual(g.passPremiumWaiting, 5)
        XCTAssertNil(g.claimPass(tier: 0, premium: true))
        g.grantPurchase("pass", transactionId: "pp")
        XCTAssertNotNil(g.claimPass(tier: 0, premium: true))
        XCTAssertNotNil(g.claimPass(tier: 0, premium: false))
        XCTAssertNil(g.claimPass(tier: 0, premium: false))
        XCTAssertNil(g.claimPass(tier: 5, premium: false))
    }

    func testBuyFrenzy() {
        let clock = Clock()
        let g = makeGame(clock)
        XCTAssertTrue(g.buyFrenzy())
        XCTAssertTrue(g.isFrenzy)
        XCTAssertFalse(g.buyFrenzy())
    }
}
