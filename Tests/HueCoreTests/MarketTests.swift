import XCTest
@testable import HueCore

final class MarketTests: XCTestCase {
    func testMarketHasSixSlotsAndRefreshes() {
        let clock = Clock()
        let g = makeGame(clock)
        let first = g.market
        XCTAssertEqual(first.count, Market.slots)
        clock.advance(Market.refreshInterval + 1)
        XCTAssertNotNil(g.state.marketRefreshAt)
        _ = g.market
        XCTAssertGreaterThan(g.state.marketRefreshAt!, clock.t)
    }

    func testBuySlotOnceAndPays() {
        let clock = Clock()
        let g = makeGame(clock)
        _ = g.market
        g.testMutate { $0.coins = 100_000; $0.gems = 1000 }
        let slot = g.state.market[0]
        XCTAssertTrue(g.buyMarketSlot(0))
        XCTAssertEqual(g.state.coins, 100_000 - slot.price)
        XCTAssertFalse(g.buyMarketSlot(0), "второй раз нельзя")
        XCTAssertEqual(g.state.cells.compactMap { $0?.item }.count, 1)
    }

    func testFreeRefreshOncePerDay() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.gems = 10 }
        XCTAssertTrue(g.refreshMarketNow())
        XCTAssertEqual(g.state.gems, 10)
        XCTAssertTrue(g.refreshMarketNow())
        XCTAssertEqual(g.state.gems, 0)
        XCTAssertFalse(g.refreshMarketNow())
    }

    func testCoinEnergyEscalatesAndLimits() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.coins = 10_000 }
        for price in Market.coinEnergyPrices {
            XCTAssertEqual(g.coinEnergyPrice, price)
            XCTAssertTrue(g.buyEnergyForCoins())
        }
        XCTAssertNil(g.coinEnergyPrice)
        XCTAssertFalse(g.buyEnergyForCoins())
        clock.advance(86400)
        XCTAssertEqual(g.coinEnergyPrice, Market.coinEnergyPrices[0])
    }

    func testRecolorPrimaryForCoinsSecondaryForGems() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.locationIndex = 1; $0.coins = 1000; $0.gems = 100 }
        g.testSet(0, .item(Item("bake", 2, .red)))
        XCTAssertTrue(g.recolor(at: 0, to: .blue))
        XCTAssertEqual(g.state.coins, 700)
        XCTAssertTrue(g.recolor(at: 0, to: .orange))
        XCTAssertEqual(g.state.gems, 91)
        XCTAssertEqual(g.piece(at: 0)?.item, Item("bake", 2, .orange))
    }

    func testNoRecolorBeforeColors() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .item(Item("paint", 2)))
        XCTAssertFalse(g.recolor(at: 0, to: .red))
    }

    func testScissors() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .item(Item("paint", 3)))
        XCTAssertTrue(g.cut(at: 0))
        XCTAssertEqual(g.state.cells.compactMap { $0?.item }, [Item("paint", 2), Item("paint", 2)])
    }

    func testFogEraser() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.coins = 1000 }
        g.testSet(0, .fog(layers: 1, hidden: .gift(1)))
        XCTAssertTrue(g.eraseFog(at: 0))
        XCTAssertEqual(g.piece(at: 0), .gift(1))
    }

    func testSkinsAndDecor() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.gems = 500; $0.coins = 5000 }
        XCTAssertTrue(g.buySkin("chef"))
        XCTAssertFalse(g.buySkin("chef"))
        XCTAssertFalse(g.buySkin("royal"), "эксклюзив не продается")
        XCTAssertTrue(g.buyDecor(location: 0, kind: 1))
        XCTAssertFalse(g.buyDecor(location: 3, kind: 0), "локация еще закрыта")
        XCTAssertEqual(g.state.decor["square/bench"], 1)
    }

    func testKeepVisitor() {
        let clock = Clock()
        let g = makeGame(clock)
        let leave = clock.t.addingTimeInterval(10)
        g.testSet(3, .visitor(Visitor(kind: "frog", wants: Item("paint", 1), leavesAt: leave)))
        XCTAssertTrue(g.keepVisitor(at: 3))
        guard case .visitor(let v)? = g.piece(at: 3) else { return XCTFail() }
        XCTAssertEqual(v.leavesAt, leave.addingTimeInterval(Balance().visitorStay))
    }
}

final class StorageAndRainbowTests: XCTestCase {
    func testRainbowUpgradesItemKeepsColor() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .rainbow)
        g.testSet(1, .item(Item("bake", 4, .purple)))
        XCTAssertTrue(g.move(from: 0, to: 1))
        XCTAssertEqual(g.piece(at: 1)?.item, Item("bake", 5, .purple))
        XCTAssertNil(g.piece(at: 0))
    }

    func testRainbowUpgradesGeneratorNotMax() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .rainbow)
        g.testSet(1, .generator(Generator("paint", 2)))
        g.move(from: 0, to: 1)
        XCTAssertEqual(g.piece(at: 0), .generator(Generator("paint", 2)), "генератор не поднимается, просто обмен")
        XCTAssertEqual(g.piece(at: 1), .rainbow)
        g.testSet(1, nil)
        g.testSet(0, .rainbow)
        g.testSet(2, .item(Item("paint", 9)))
        g.move(from: 0, to: 2)
        // высшую ступень не поднимает: просто меняются местами
        XCTAssertEqual(g.piece(at: 0)?.item, Item("paint", 9))
        XCTAssertEqual(g.piece(at: 2), .rainbow)
    }

    func testStorageAnythingMovable() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(0, .generator(Generator("flower", 1)))
        g.testSet(1, .chest(.gems, 0))
        g.testSet(2, .fog(layers: 1, hidden: nil))
        XCTAssertTrue(g.store(at: 0))
        XCTAssertTrue(g.store(at: 1))
        XCTAssertFalse(g.store(at: 2))
        XCTAssertEqual(g.state.storage.count, 2)
        let cell = g.retrieve(storageIndex: 0)
        XCTAssertEqual(g.piece(at: cell!), .generator(Generator("flower", 1)))
    }

    func testStorageSlotsForGemsEscalate() {
        let clock = Clock()
        let g = makeGame(clock)
        // the first slots are for coins now (Igor Dec 21 coin sinks), then gems escalate
        g.testMutate { $0.gems = 25; $0.storageSize += Market.storageCoinPrices.count }
        XCTAssertEqual(g.storageSlotPrice, 10)
        XCTAssertTrue(g.buyStorageSlot())
        XCTAssertEqual(g.storageSlotPrice, 15)
        XCTAssertTrue(g.buyStorageSlot())
        XCTAssertFalse(g.buyStorageSlot())
        XCTAssertEqual(g.state.storageSize, Balance().storageSize + Market.storageCoinPrices.count + 2)
    }

    func testFullBoardRewardGoesToStorage() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { s in for i in s.cells.indices { s.cells[i] = .item(Item("paint", 0)) } }
        g.placeOrPend(.rainbow)
        XCTAssertEqual(g.state.storage, [.rainbow])
    }

    func testMarketRefreshEscalates() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.gems = 100 }
        XCTAssertNil(g.marketRefreshPrice)
        g.refreshMarketNow()
        XCTAssertEqual(g.marketRefreshPrice, 10)
        g.refreshMarketNow()
        XCTAssertEqual(g.marketRefreshPrice, 20)
        g.refreshMarketNow()
        XCTAssertEqual(g.marketRefreshPrice, 40)
        XCTAssertEqual(g.state.gems, 70)
    }

    func testPassAndRaceGiveRainbow() {
        XCTAssertEqual(Shop.passReward(tier: 2, premium: true), .rainbow)
        XCTAssertEqual(Race.reward(step: 9).chests, [.rainbow])
        XCTAssertEqual(Race.reward(step: 10).chests, [.rainbow])
    }
}
