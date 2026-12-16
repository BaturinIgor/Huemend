import XCTest
@testable import HueCore

final class TrailTests: XCTestCase {
    func testRollMovesAndSpendsBet() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.dice = 10 }
        XCTAssertTrue(g.rollDice(bet: 3))
        XCTAssertEqual(g.state.dice >= 7, true)
        guard case .diceRolled(let a, let b, let bet, let cell)? = g.events.first(where: { if case .diceRolled = $0 { return true }; return false }) else {
            return XCTFail("нет броска")
        }
        XCTAssertEqual(bet, 3)
        XCTAssertEqual(cell, (a + b) % Trail.cells.count)
        XCTAssertEqual(g.state.trailPos, cell)
    }

    func testNotEnoughDice() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.dice = 2 }
        XCTAssertFalse(g.rollDice(bet: 3))
        XCTAssertFalse(g.rollDice(bet: 4), "ставка только 1/2/3/5")
    }

    func testMilestoneThresholds() {
        XCTAssertEqual((0..<11).map(Trail.milestone), [5, 10, 25, 50, 100, 250, 500, 1000, 1100, 1200, 1300])
    }

    func testMilestonesByDiceThrownWithBets() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.dice = 100 }
        g.rollDice(bet: 5)
        XCTAssertEqual(g.state.diceMilestones, 1)
        XCTAssertTrue(g.events.contains(.diceMilestone(0, threshold: 5)))
        g.rollDice(bet: 5)
        XCTAssertEqual(g.state.diceThrown, 10)
        XCTAssertEqual(g.state.diceMilestones, 2)
        for _ in 0..<3 { g.rollDice(bet: 5) }
        XCTAssertEqual(g.state.diceMilestones, 3, "25 кубиков")
    }

    func testMilestone1000GivesDecorAndContinues() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.dice = 10; $0.diceThrown = 999; $0.diceMilestones = 7 }
        g.rollDice(bet: 1)
        XCTAssertTrue(g.state.purchased.contains("decor_dice_7"))
        g.testMutate { $0.diceThrown = 1099 }
        g.rollDice(bet: 1)
        XCTAssertEqual(g.state.diceMilestones, 9)
    }

    func testDiceFromOrdersCapped() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.dice = Trail.diceCap }
        let order = g.state.orders[0]
        for (i, need) in order.needs.enumerated() { g.testSet(i, .item(need)) }
        g.deliver(orderId: order.id)
        XCTAssertEqual(g.state.dice, Trail.diceCap)
        g.grantPurchase("dice_s", transactionId: "d")
        XCTAssertEqual(g.state.dice, Trail.diceCap + 30)
    }

    func testJackpotScalesWithBet() {
        let clock = Clock()
        let g = makeGame(clock)
        let gems = g.state.gems
        g.grantTrailCell(.jackpot, bet: 5)
        XCTAssertEqual(g.state.gems, gems + 125)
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
