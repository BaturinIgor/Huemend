import XCTest
@testable import HueCore

final class WheelTests: XCTestCase {
    func testOddsSumTo100AndJackpotIsRare() {
        XCTAssertEqual(Wheel.sectors.reduce(0) { $0 + $1.weight }, 1000)
        XCTAssertEqual(Wheel.odds.first { $0.prize == .jackpot }!.percent, 0.1, accuracy: 0.0001)
        let common = Wheel.odds.prefix(2).reduce(0) { $0 + $1.percent }
        XCTAssertEqual(common, 42, accuracy: 0.001)
    }

    func testSpinSpendsBet() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.spins = 10 }
        XCTAssertNotNil(g.spinWheel(bet: 3))
        XCTAssertEqual(g.state.spinsTotal, 3)
        XCTAssertTrue(g.events.contains { if case .wheelSpun(_, 3) = $0 { return true }; return false })
    }

    func testNotEnoughSpinsOrBadBet() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.spins = 2 }
        XCTAssertNil(g.spinWheel(bet: 3))
        XCTAssertNil(g.spinWheel(bet: 4))
    }

    func testMilestoneThresholds() {
        XCTAssertEqual((0..<11).map(Wheel.milestone), [5, 10, 25, 50, 100, 250, 500, 1000, 1100, 1200, 1300])
    }

    func testMilestonesBySpinsWithBets() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.spins = 100 }
        g.spinWheel(bet: 5)
        XCTAssertEqual(g.state.spinMilestones, 1)
        XCTAssertTrue(g.events.contains(.spinMilestone(0, threshold: 5)))
        g.spinWheel(bet: 5)
        XCTAssertEqual(g.state.spinMilestones, 2)
        for _ in 0..<3 { g.spinWheel(bet: 5) }
        XCTAssertEqual(g.state.spinMilestones, 3, "25 прокруток")
    }

    func testMilestone1000GivesDecorAndContinues() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.spins = 10; $0.spinsTotal = 999; $0.spinMilestones = 7 }
        g.spinWheel()
        XCTAssertTrue(g.state.purchased.contains("decor_wheel_7"))
        g.testMutate { $0.spinsTotal = 1099 }
        g.spinWheel()
        XCTAssertEqual(g.state.spinMilestones, 9)
    }

    func testJackpotPityAndContents() {
        let clock = Clock()
        let g = makeGame(clock)
        g.update()
        g.testMutate { $0.spins = 5; $0.spinsSinceJackpot = Wheel.jackpotPity - 1; $0.energy = 0; $0.energyUpdatedAt = clock.t }
        let idx = g.spinWheel()
        XCTAssertEqual(Wheel.sectors[idx!].prize, .jackpot)
        XCTAssertTrue(g.events.contains(.jackpot))
        XCTAssertGreaterThanOrEqual(g.state.energy, Wheel.jackpotEnergy)
        XCTAssertEqual(g.state.packs["diamond"], 1)
        XCTAssertEqual(g.state.cards.filter { Album.stars(of: $0.key) == 5 }.count, 1)
        XCTAssertEqual(g.state.spinsSinceJackpot, 0)
    }

    func testDistributionRoughlyMatchesOdds() {
        let clock = Clock()
        let g = makeGame(clock)
        var counts = [Int](repeating: 0, count: Wheel.sectors.count)
        for _ in 0..<20000 { counts[g.rollSector()] += 1 }
        XCTAssertEqual(Double(counts[0]) / 20000, 0.22, accuracy: 0.02)
    }

    func testSpinsFromOrdersCapped() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.spins = Wheel.spinCap }
        let order = g.state.orders[0]
        for (i, need) in order.needs.enumerated() { g.testSet(i, .item(need)) }
        g.deliver(orderId: order.id)
        XCTAssertEqual(g.state.spins, Wheel.spinCap)
        g.grantPurchase("spins_s", transactionId: "d")
        XCTAssertEqual(g.state.spins, Wheel.spinCap + 30)
    }
}

final class DailyTests: XCTestCase {
    func testGoldenHour() {
        let clock = Clock()
        let g = makeGame(clock)
        let midnight = floor(clock.t.timeIntervalSince1970 / 86400) * 86400
        clock.t = Date(timeIntervalSince1970: midnight + 9 * 3600 + 60)
        XCTAssertTrue(g.isGoldenHour)
        clock.t = Date(timeIntervalSince1970: midnight + 10 * 3600)
        XCTAssertFalse(g.isGoldenHour)
        clock.t = Date(timeIntervalSince1970: midnight + 17 * 3600 + 29 * 60)
        XCTAssertTrue(g.isGoldenHour)
    }

    func testWeekend() {
        let clock = Clock()
        let g = makeGame(clock)
        XCTAssertFalse(g.isWeekend) // пятница
        clock.advance(86400)
        XCTAssertTrue(g.isWeekend)
    }

    func testQuestsProgressAndChest() {
        let clock = Clock()
        let g = makeGame(clock)
        g.update()
        XCTAssertEqual(g.state.quests.count, 3)
        XCTAssertFalse(g.claimQuestChest())
        g.testMutate { s in for i in s.quests.indices { s.quests[i].progress = s.quests[i].target } }
        let gems = g.state.gems
        XCTAssertTrue(g.claimQuestChest())
        XCTAssertEqual(g.state.questStreak, 1)
        XCTAssertGreaterThan(g.state.gems, gems)
        XCTAssertFalse(g.claimQuestChest())
    }

    func testMergeCountsForQuest() {
        let clock = Clock()
        let g = makeGame(clock)
        g.update()
        g.testMutate { $0.quests = [Quest(kind: .merge, target: 2), Quest(kind: .order, target: 1), Quest(kind: .spawn, target: 1)] }
        g.testSet(0, .item(Item("paint", 0)))
        g.testSet(1, .item(Item("paint", 0)))
        g.move(from: 0, to: 1)
        XCTAssertEqual(g.state.quests[0].progress, 1)
    }

    func testStreakBreaksAfterMissedDay() {
        let clock = Clock()
        let g = makeGame(clock)
        g.update()
        g.testMutate { s in for i in s.quests.indices { s.quests[i].progress = s.quests[i].target } }
        g.claimQuestChest()
        clock.advance(86400)
        g.update()
        g.testMutate { s in for i in s.quests.indices { s.quests[i].progress = s.quests[i].target } }
        g.claimQuestChest()
        XCTAssertEqual(g.state.questStreak, 2)
        clock.advance(2 * 86400)
        g.update()
        XCTAssertEqual(g.state.questStreak, 0)
    }
}
