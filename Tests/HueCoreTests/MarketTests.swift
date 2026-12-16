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
