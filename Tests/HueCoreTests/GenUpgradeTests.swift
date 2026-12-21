import XCTest
@testable import HueCore

final class GenUpgradeTests: XCTestCase {
    func testUpgradeCostsCoinsAndCaps() {
        let g = makeGame(Clock())
        g.testMutate { $0.coins = 100_000 }
        let start = g.state.coins
        for _ in 0..<Market.genMaxLevel { XCTAssertTrue(g.upgradeGenerator("paint")) }
        XCTAssertEqual(g.genLevel("paint"), Market.genMaxLevel)
        XCTAssertNil(g.genUpgradePrice("paint"))
        XCTAssertFalse(g.upgradeGenerator("paint"))
        XCTAssertEqual(start - g.state.coins, Market.genUpgradeCoins.reduce(0, +))
    }

    func testStorageFirstSlotsForCoins() {
        let g = makeGame(Clock())
        g.testMutate { $0.coins = 10_000; $0.gems = 0 }
        let size = g.state.storageSize
        for _ in Market.storageCoinPrices { XCTAssertTrue(g.buyStorageSlot()) }
        XCTAssertEqual(g.state.storageSize, size + Market.storageCoinPrices.count)
        XCTAssertEqual(g.storageSlotCost?.currency, .gems)
        XCTAssertFalse(g.buyStorageSlot())
    }
}
