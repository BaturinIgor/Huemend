import XCTest
@testable import HueCore

extension Clock {
    /// Переводит часы на ближайшую неделю нужной мини-игры.
    func moveTo(_ game: MiniGame) {
        while MiniGames.game(at: t) != game { advance(86400) }
    }
}

final class MiniGameTests: XCTestCase {
    func testWeeklyRotation() {
        let clock = Clock()
        var seen: [MiniGame] = []
        for _ in 0..<3 {
            let g = MiniGames.game(at: clock.t)
            seen.append(g)
            clock.advance(7 * 86400)
        }
        XCTAssertEqual(Set(seen), Set(MiniGame.allCases))
    }

    func testOnlyCurrentGamePlayable() {
        let clock = Clock()
        clock.moveTo(.wheel)
        let g = makeGame(clock)
        g.testMutate { $0.brushes = 10 }
        XCTAssertFalse(g.rollDice())
        XCTAssertNil(g.dropPaint())
        XCTAssertNotNil(g.spinWheel())
        XCTAssertEqual(g.state.brushes, 9)
    }

    func testMilestoneThresholds() {
        XCTAssertEqual((0..<11).map(MiniGames.milestone), [5, 10, 25, 50, 100, 250, 500, 1000, 1100, 1200, 1300])
    }

    func testMilestonesSharedAcrossGames() {
        let clock = Clock()
        clock.moveTo(.trail)
        let g = makeGame(clock)
        g.testMutate { $0.brushes = 100 }
        // bets are capped at ×2: three rolls = 6 plays, past the first milestone (5)
        for _ in 0..<3 { g.rollDice(bet: 2) }
        XCTAssertEqual(g.state.playMilestones, 1)
        clock.moveTo(.drip)
        for _ in 0..<2 { g.dropPaint(bet: 2) }
        XCTAssertEqual(g.state.playsTotal, 10)
        XCTAssertEqual(g.state.playMilestones, 2)
        XCTAssertTrue(g.events.contains(.playMilestone(1, threshold: 10)))
    }

    func testBadBetAndNoBrushes() {
        let clock = Clock()
        clock.moveTo(.wheel)
        let g = makeGame(clock)
        g.testMutate { $0.brushes = 2 }
        XCTAssertNil(g.spinWheel(bet: 3))
        XCTAssertNil(g.spinWheel(bet: 4))
    }

    func testWheelOdds() {
        XCTAssertEqual(Wheel.sectors.reduce(0) { $0 + $1.weight }, 1000)
        XCTAssertEqual(Wheel.odds.first { $0.prize == .jackpot }!.percent, 0.1, accuracy: 0.0001)
        let clock = Clock()
        let g = makeGame(clock)
        var counts = [Int](repeating: 0, count: Wheel.sectors.count)
        for _ in 0..<20000 { counts[g.rollSector()] += 1 }
        XCTAssertEqual(Double(counts[0]) / 20000, 0.34, accuracy: 0.02)
    }

    func testDripOddsAndPath() {
        XCTAssertEqual(Drip.odds.reduce(0) { $0 + $1.percent }, 100, accuracy: 0.0001)
        XCTAssertEqual(Drip.odds[0].percent, 100.0 / 1024, accuracy: 0.0001)
        XCTAssertEqual(Drip.odds[5].percent, 25200.0 / 1024, accuracy: 0.0001)
        let clock = Clock()
        clock.moveTo(.drip)
        let g = makeGame(clock)
        g.testMutate { $0.brushes = 10 }
        let r = g.dropPaint(bet: 2)!
        XCTAssertEqual(r.path.count, Drip.rows)
        XCTAssertEqual(r.slot, r.path.filter { $0 }.count)
    }

    func testJackpotPitySharedByWheelAndDrip() {
        let clock = Clock()
        clock.moveTo(.drip)
        let g = makeGame(clock)
        g.update()
        g.testMutate { $0.brushes = 5; $0.playsSinceJackpot = MiniGames.jackpotPity - 1; $0.energy = 0; $0.energyUpdatedAt = clock.t }
        let r = g.dropPaint()!
        XCTAssertEqual(r.slot, 0)
        XCTAssertTrue(g.events.contains(.jackpot))
        XCTAssertGreaterThanOrEqual(g.state.energy, MiniGames.jackpotEnergy)
        XCTAssertEqual(g.state.cards.filter { Album.stars(of: $0.key) == 5 }.count, 1)
        XCTAssertEqual(g.state.playsSinceJackpot, 0)
        XCTAssertEqual(g.state.equippedSkin, "jackpot", "a won skin is worn at once")
        XCTAssertLessThan(g.state.energy, MiniGames.jackpotEnergy * 2, "a pity jackpot pays x1")
    }

    func testTrailMovesAndLaps() {
        let clock = Clock()
        clock.moveTo(.trail)
        let g = makeGame(clock)
        g.testMutate { $0.brushes = 10; $0.trailPos = Trail.cells.count - 1 }
        XCTAssertTrue(g.rollDice(bet: 1))
        XCTAssertEqual(g.state.trailLap, 1)
        XCTAssertTrue(g.events.contains(.lapCompleted(1)))
    }

    func testBrushesFromOrdersCapped() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.brushes = MiniGames.brushCap }
        let order = g.state.orders[0]
        for (i, need) in order.needs.enumerated() { g.testSet(i, .item(need)) }
        g.deliver(orderId: order.id)
        XCTAssertEqual(g.state.brushes, MiniGames.brushCap)
        g.grantPurchase("brushes_s", transactionId: "d")
        XCTAssertEqual(g.state.brushes, MiniGames.brushCap + 30)
    }

    func testJackpotScalesWithBet() {
        let clock = Clock()
        let g = makeGame(clock)
        let e = g.state.energy
        g.grantPrize(.energy(50), bet: 5)
        XCTAssertEqual(g.state.energy, e + 250)
    }
}

final class DailyTests: XCTestCase {
    func testGoldenHour() {
        let clock = Clock()
        let g = makeGame(clock)
        let midnight = floor(clock.t.timeIntervalSince1970 / 86400) * 86400
        clock.t = Date(timeIntervalSince1970: midnight + 12 * 3600 + 60)
        XCTAssertTrue(g.isGoldenHour)
        clock.t = Date(timeIntervalSince1970: midnight + 13 * 3600)
        XCTAssertFalse(g.isGoldenHour)
        clock.t = Date(timeIntervalSince1970: midnight + 20 * 3600 + 29 * 60)
        XCTAssertTrue(g.isGoldenHour)
        // the hour follows the player's own clock
        g.utcOffset = 3 * 3600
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
        // one missed day keeps the streak
        clock.advance(2 * 86400)
        g.update()
        XCTAssertEqual(g.state.questStreak, 2)
        // two missed days in a row break it
        clock.advance(86400)
        g.update()
        XCTAssertEqual(g.state.questStreak, 0)
    }
}
