import XCTest
@testable import HueCore

final class WorkshopTests: XCTestCase {
    func testBuildProduceCollectShip() {
        let c = Clock()
        let g = makeGame(c)
        g.testMutate { $0.level = Workshops.minLevel; $0.coins = 100_000; $0.locationIndex = 0 }
        XCTAssertTrue(g.workshopAvailable("willow"))
        XCTAssertFalse(g.workshopAvailable("gus"))
        XCTAssertFalse(g.upgradeWorkshop("gus"))
        XCTAssertTrue(g.upgradeWorkshop("willow"))          // free build
        XCTAssertEqual(g.workshopLevel("willow"), 1)
        XCTAssertEqual(g.state.deliveries.count, Workshops.deliverySlots)
        XCTAssertEqual(g.workshopReady("willow"), 0)
        c.advance(Workshops.cycle("willow") * 2 + 10)
        XCTAssertEqual(g.workshopReady("willow"), 2)
        c.advance(Workshops.cycle("willow") * 10)
        XCTAssertEqual(g.workshopReady("willow"), Workshops.capacity(level: 1))   // capped
        XCTAssertEqual(g.collectWorkshop("willow"), 4)
        XCTAssertEqual(g.workshopReady("willow"), 0)
        // ship a crate the stock covers
        g.testMutate { $0.goods["willow"] = 50 }
        let energy = g.state.energy
        XCTAssertTrue(g.canShip(0))
        XCTAssertTrue(g.ship(0))
        XCTAssertGreaterThan(g.state.energy, energy)
        XCTAssertFalse(g.canShip(0))                          // cooling down
        c.advance(Workshops.deliveryCooldown + 1)
        g.tick()
        XCTAssertNil(g.state.deliveries[0].readyAt)
    }

    func testUpgradeCostsAndCourier() {
        let c = Clock()
        let g = makeGame(c)
        g.testMutate { $0.level = Workshops.minLevel; $0.coins = 100_000; $0.locationIndex = 7 }
        let start = g.state.coins
        for _ in 0..<Workshops.maxLevel { XCTAssertTrue(g.upgradeWorkshop("mira")) }
        XCTAssertNil(g.workshopPrice("mira"))
        XCTAssertEqual(start - g.state.coins, (1...3).map { Workshops.price("mira", level: $0) }.reduce(0, +))
        XCTAssertTrue(g.hireCourier())
        c.advance(Workshops.cycle("mira") + 5)
        g.tick()
        XCTAssertEqual(g.state.goods["mira"], 3)
        XCTAssertEqual(g.workshopReady("mira"), 0)
    }

    func testFountainSteps() {
        let c = Clock()
        let g = makeGame(c)
        g.testMutate { $0.level = Fountain.minLevel; $0.coins = 100_000 }
        XCTAssertEqual(g.throwCoins(500), [0])
        XCTAssertEqual(g.fountainStage, 0)
        _ = g.throwCoins(100_000)
        XCTAssertEqual(g.state.fountainPaid, Fountain.steps.count)
        XCTAssertEqual(g.fountainStage, 2)
        XCTAssertEqual(g.state.fountainCoins, Fountain.steps.last)
        XCTAssertEqual(g.throwCoins(100), [])
        c.advance(32 * 86400)
        g.tick()
        XCTAssertEqual(g.state.fountainPaid, 0)
    }

    func testWardrobeBonus() {
        let g = makeGame(Clock())
        g.testMutate { $0.level = Wardrobe.minLevel; $0.coins = 1_000_000 }
        XCTAssertTrue(g.buyOutfit("willow", 0))
        XCTAssertEqual(g.state.wearing["willow"], 0)
        XCTAssertFalse(g.buyOutfit("willow", 0))
        XCTAssertEqual(g.wardrobeBonus, 0)
        XCTAssertFalse(g.claimWardrobeGift(0))
        _ = g.buyOutfit("willow", 1); _ = g.buyOutfit("toby", 0)
        XCTAssertEqual(g.wardrobeBonus, 1)
        let gems = g.state.gems
        XCTAssertTrue(g.claimWardrobeGift(0))
        XCTAssertEqual(g.state.gems, gems + 20)
        XCTAssertFalse(g.claimWardrobeGift(0))
        for v in Workshops.order { for k in 0..<2 { _ = g.buyOutfit(v, k) } }
        XCTAssertEqual(g.wardrobeBonus, Wardrobe.fullSetBonus)
        XCTAssertTrue(g.wardrobeGiftReady(3))
        g.wear("willow", nil)
        XCTAssertNil(g.state.wearing["willow"])
    }
}

final class StudioTests: XCTestCase {
    func testPaintingFlow() {
        let g = makeGame(Clock())
        g.testMutate { $0.level = Studio.minLevel; $0.coins = 10_000; $0.paint = [0, 0, 0, 0, 0, 0] }
        XCTAssertEqual(g.fillRegion(1, color: 0, total: 3), .noPaint)
        XCTAssertTrue(g.buyPaint(0))
        XCTAssertEqual(g.paintFills(0), Studio.jarFills)
        XCTAssertEqual(g.fillRegion(1, color: 0, total: 3), .filled)
        XCTAssertEqual(g.fillRegion(1, color: 0, total: 3), .invalid)
        XCTAssertEqual(g.fillRegion(2, color: 0, total: 3), .filled)
        let gems = g.state.gems
        XCTAssertEqual(g.fillRegion(3, color: 0, total: 3), .finished(gems: Studio.doneGems))
        XCTAssertEqual(g.state.gems, gems + Studio.doneGems)
        XCTAssertEqual(g.state.paintIndex, 1)
        XCTAssertEqual(g.state.paintingsDone, [0])
        XCTAssertTrue(g.buyFrame(0, 2))
        XCTAssertFalse(g.buyFrame(0, 1))
    }

    func testLotteryDailyLimit() {
        let c = Clock()
        let g = makeGame(c)
        g.testMutate { $0.level = Lottery.minLevel; $0.coins = 100_000 }
        for _ in 0..<Lottery.dailyTickets { XCTAssertNotNil(g.drawLottery()) }
        XCTAssertNil(g.drawLottery())
        c.advance(86400)
        XCTAssertEqual(g.lotteryLeft, Lottery.dailyTickets)
    }

    func testLotteryLuckMeterGivesJackpot() {
        let c = Clock()
        let g = makeGame(c)
        g.testMutate { $0.level = Lottery.minLevel; $0.coins = 1_000_000 }
        XCTAssertEqual(Lottery.totalWeight, 100)
        var got = false
        for i in 0..<Lottery.luckMax {
            if g.lotteryLeft == 0 { c.advance(86400) }
            let r = g.drawLottery()
            if r == Lottery.jackpot { got = true; break }
            XCTAssertEqual(g.state.lotteryLuck, i + 1)
        }
        XCTAssertTrue(got)
        XCTAssertEqual(g.state.lotteryLuck, 0)
    }
}
