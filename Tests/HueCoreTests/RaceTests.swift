import XCTest
@testable import HueCore

final class ChestTests: XCTestCase {
    func testChestsMergeAndOpen() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .chest(.gems, 0))
        g.testSet(1, .chest(.gems, 0))
        XCTAssertTrue(g.move(from: 0, to: 1))
        XCTAssertEqual(g.piece(at: 1), .chest(.gems, 1))
        let gems = g.state.gems
        XCTAssertTrue(g.tap(at: 1))
        XCTAssertEqual(g.state.gems, gems + Game.chestAmount(.gems, tier: 1))
        XCTAssertNil(g.piece(at: 1))
    }

    func testDifferentChestsSwap() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .chest(.gems, 0))
        g.testSet(1, .chest(.energy, 0))
        g.move(from: 0, to: 1)
        XCTAssertEqual(g.piece(at: 0), .chest(.energy, 0))
    }

    func testEnergyChestCanExceedMax() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .chest(.energy, 2))
        g.tap(at: 0)
        XCTAssertEqual(g.state.energy, Balance().energyMax + Game.chestAmount(.energy, tier: 2))
    }
}

final class RaceTests: XCTestCase {
    func startedRace(_ clock: Clock) -> Game {
        let g = makeGame(clock)
        g.testMutate { $0.level = Race.minLevel }
        g.update()
        return g
    }

    func testNoRaceBeforeMinLevel() {
        let clock = Clock()
        let g = makeGame(clock)
        g.update()
        XCTAssertNil(g.state.race)
    }

    func testRaceStartsInWindowAndOnlyOnce() {
        let clock = Clock()
        let g = startedRace(clock)
        XCTAssertNotNil(g.raceWindow(at: clock.t))
        XCTAssertNotNil(g.state.race)
        let idx = g.state.race!.index
        g.testMutate { $0.race = nil }
        g.update()
        XCTAssertNil(g.state.race, "та же гонка не начинается заново")
        XCTAssertEqual(g.state.lastRaceIndex, idx)
    }

    func testRaceEnds() {
        let clock = Clock()
        let g = startedRace(clock)
        clock.t = g.state.race!.endsAt.addingTimeInterval(1)
        g.update()
        XCTAssertNil(g.state.race)
    }

    func testPointsByDifficulty() {
        let easy = Order(id: 1, villager: "mira", needs: [Item("paint", 1)], coins: 0, stars: 0, xp: 0)
        let hard = Order(id: 2, villager: "mira", needs: [Item("paint", 5), Item("flower", 3)], coins: 0, stars: 0, xp: 0, bigOfDay: true)
        XCTAssertEqual(Game.racePoints(for: easy), 2)
        XCTAssertEqual(Game.racePoints(for: hard), (32 + 8) * 2)
    }

    func testStepsAndChests() {
        let clock = Clock()
        let g = startedRace(clock)
        g.addRacePoints(Race.thresholds[2])
        XCTAssertEqual(g.state.race?.stepsGiven, 3)
        XCTAssertTrue(g.events.contains(.raceStep(2, chest: .copper)))
        XCTAssertEqual(g.raceNextChest?.chest, .silver)
        g.addRacePoints(Race.thresholds.last!)
        XCTAssertEqual(g.state.race?.stepsGiven, 12)
        XCTAssertTrue(g.events.contains(.raceStep(11, chest: .diamond)))
        XCTAssertTrue(g.state.purchased.contains("skin_painter_diamond"))
        XCTAssertTrue(g.state.cells.contains { if case .generator(let x)? = $0 { return x.tier == 4 }; return false })
        XCTAssertNil(g.raceNextChest)
    }

    func testDeliverAddsRacePoints() {
        let clock = Clock()
        let g = startedRace(clock)
        let order = g.state.orders[0]
        for (i, need) in order.needs.enumerated() { g.testSet(i, .item(need)) }
        g.deliver(orderId: order.id)
        XCTAssertEqual(g.state.race?.points, Game.racePoints(for: order))
    }

    func testDiamondNeedsMoreThanFreeEnergy() {
        // energy that comes by itself in the 3 days of a race: regeneration plus a full bar
        let free = Int(3 * 86400 / Balance().energyRegen) + Balance().energyMax
        // a point is one first-tier piece; bots (round 11) make about 1.8 of them per energy
        let points = free * 18 / 10
        // round 11 bots: chests, mini-games and the album about triple the bare regeneration for an everyday
        // player (gold), so diamond sits above that and below what a strong player makes (about 5 times)
        XCTAssertGreaterThan(Race.thresholds.last!, points * 2)
        XCTAssertLessThan(Race.thresholds.last!, points * 4)
        XCTAssertLessThan(Race.thresholds[8], points * 3 / 2)  // gold: an everyday player
        XCTAssertLessThan(Race.thresholds[5], points / 2)      // silver: a casual player
        XCTAssertEqual(Race.thresholds, Race.thresholds.sorted())
    }

    func testRaceAlmostOffer() {
        let clock = Clock()
        let g = startedRace(clock)
        // 88% of the way from copper to silver
        g.addRacePoints(Race.thresholds[2] + (Race.thresholds[5] - Race.thresholds[2]) * 88 / 100)
        clock.t = g.state.race!.endsAt.addingTimeInterval(-3600)
        g.testMutate { $0.locationIndex = 1 }
        XCTAssertTrue(g.offers().contains { $0.reason == .raceAlmost && $0.productId == "race_push" })
    }
}
