import XCTest
@testable import HueCore

final class GoldenTests: XCTestCase {
    /// A game with the whole valley restored and plenty of room on the board.
    private func finished(_ clock: Clock) -> Game {
        let g = makeGame(clock)
        g.testMutate { st in
            st.locationIndex = g.catalog.locations.count - 1
            st.restored = g.catalog.locations.flatMap { l in l.objects.map { "\(l.id)/\($0.id)" } }
            st.stars = 0; st.coins = 0; st.gems = 0
        }
        return g
    }

    func testLapOpensOnlyWhenTheValleyIsRestored() {
        let clock = Clock()
        let g = makeGame(clock)
        XCTAssertFalse(g.goldenOpen)
        XCTAssertNil(g.nextGolden)
        XCTAssertFalse(g.gild())
        let done = finished(clock)
        XCTAssertTrue(done.goldenOpen)
        XCTAssertFalse(done.goldenFinished)
        XCTAssertEqual(done.goldenTotal, 64)
        let t = done.nextGolden!
        XCTAssertEqual(t.location, "square")
        XCTAssertEqual(t.objectIndex, 0)
        XCTAssertEqual(t.stars, done.balance.goldenStarsBase)
        XCTAssertEqual(t.coins, done.balance.goldenStarsBase * done.balance.goldenCoinsPerStar)
        XCTAssertEqual(done.goldenPrice(location: 7).stars, done.balance.goldenStarsBase + 7 * done.balance.goldenStarsStep)
        XCTAssertFalse(done.canGild)
        XCTAssertFalse(done.gild())
    }

    func testGildingTakesStarsAndCoinsAndPays() {
        let clock = Clock()
        let g = finished(clock)
        let t = g.nextGolden!
        g.testMutate { $0.stars = t.stars + 7; $0.coins = t.coins + 11 }
        XCTAssertTrue(g.canGild)
        // a high level, so that the XP of gilding does not add a level's energy to the count
        g.testMutate { $0.level = 60; $0.xp = 0 }
        let energy = g.state.energy
        XCTAssertTrue(g.gild())
        XCTAssertEqual(g.state.level, 60)
        // every object gives a little energy back
        XCTAssertEqual(g.state.energy, energy + Golden.objectEnergy)
        XCTAssertTrue(t.rewards.contains(.energy(Golden.objectEnergy)))
        XCTAssertEqual(g.state.stars, 7)
        XCTAssertEqual(g.state.coins, 11)
        XCTAssertTrue(g.isGilded(location: "square", object: t.object))
        XCTAssertEqual(g.gildedCount("square"), 1)
        XCTAssertEqual(g.goldProgress("square"), 1.0 / 8, accuracy: 0.001)
        XCTAssertTrue(g.events.contains(.objectGilded(location: "square", object: t.object, rewards: t.rewards)))
        // the first reward in turn is an energy chest on the board
        XCTAssertTrue(g.state.cells.contains { $0 == .chest(.energy, 1) } || g.state.storage.contains(.chest(.energy, 1)))
        XCTAssertEqual(g.nextGolden?.objectIndex, 1)
    }

    func testStarsAreKeptForGildingAndBecomeCoinsOnlyAfterTheLap() {
        let clock = Clock()
        let g = finished(clock)
        let order = Order(id: 90, villager: "bun", needs: [Item("paint", 1)], coins: 0, stars: 3, xp: 0)
        g.testMutate { $0.orders = [order] }
        g.testSet(0, .item(Item("paint", 1)))
        XCTAssertTrue(g.deliver(orderId: 90))
        XCTAssertEqual(g.state.stars, 3)
    }

    func testLocationAndValleyRewards() {
        let clock = Clock()
        let g = finished(clock)
        let cap = g.energyCap
        var locations = 0
        var n = 0
        while let t = g.nextGolden {
            n += 1
            g.testClearBoard()
            g.testMutate { $0.stars = t.stars + (t.lastInValley ? 10 : 0); $0.coins = t.coins; $0.storage = [] }
            let coins = g.state.coins - t.coins
            XCTAssertTrue(g.gild())
            if t.lastInLocation {
                locations += 1
                XCTAssertTrue(g.events.contains(.locationGilded(t.location, rewards: Golden.locationRewards)))
                XCTAssertEqual(g.goldProgress(t.location), 1)
            }
            if t.lastInValley {
                XCTAssertTrue(g.events.contains(.valleyGilded(rewards: Golden.valleyRewards)))
                // the 10 spare stars turned into coins
                XCTAssertEqual(g.state.stars, 0)
                XCTAssertEqual(g.state.coins, coins + 10 * g.balance.finishedStarCoins)
            }
            if n > 100 { break }
        }
        XCTAssertEqual(n, 64)
        XCTAssertEqual(locations, 8)
        XCTAssertTrue(g.goldenFinished)
        XCTAssertFalse(g.goldenOpen)
        XCTAssertEqual(g.energyCap, cap + 8 * Golden.locationEnergyCap)
        XCTAssertEqual(g.treasurePacks, 1)
        XCTAssertFalse(g.gild())
        // from now on stars are paid as coins
        let order = Order(id: 91, villager: "bun", needs: [Item("paint", 1)], coins: 0, stars: 3, xp: 0)
        g.testMutate { $0.orders = [order]; $0.coins = 0 }
        g.testSet(0, .item(Item("paint", 1)))
        XCTAssertTrue(g.deliver(orderId: 91))
        XCTAssertEqual(g.state.stars, 0)
        XCTAssertGreaterThanOrEqual(g.state.coins, 3 * g.balance.finishedStarCoins)
    }

    func testEnergyRegeneratesUpToTheBiggerCap() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.energyCapBonus = 10; $0.energy = g.balance.energyMax; $0.energyUpdatedAt = clock.t }
        clock.advance(g.regenInterval * 30)
        g.refreshEnergy()
        XCTAssertEqual(g.state.energy, g.balance.energyMax + 10)
        XCTAssertNil(g.nextEnergyIn)
    }

    func testOldSaveWithoutGoldenFieldsStillLoads() throws {
        let clock = Clock()
        let g = makeGame(clock)
        var json = try JSONSerialization.jsonObject(with: g.state.encoded()) as! [String: Any]
        json.removeValue(forKey: "gilded")
        json.removeValue(forKey: "energyCapBonus")
        let s = try GameState.decoded(JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(s.gilded, [])
        XCTAssertEqual(s.energyCapBonus, 0)
        XCTAssertEqual(s.level, g.state.level)
    }
}
