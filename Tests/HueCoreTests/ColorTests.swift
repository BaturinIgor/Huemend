import XCTest
@testable import HueCore

final class ColorTests: XCTestCase {
    func testMixRules() {
        XCTAssertEqual(PaintColor.mix(.red, .yellow), .orange)
        XCTAssertEqual(PaintColor.mix(.blue, .yellow), .green)
        XCTAssertEqual(PaintColor.mix(.red, .blue), .purple)
        XCTAssertEqual(PaintColor.mix(.red, .red), .red)
        XCTAssertEqual(PaintColor.mix(.orange, .blue), .blue)
        XCTAssertEqual(PaintColor.mix(nil, .blue), .blue)
        XCTAssertNil(PaintColor.mix(nil, nil))
    }

    func testDifferentColorsMergeIntoMix() {
        let clock = Clock()
        var b = Balance(); b.luckyChance = 0
        let g = makeGame(clock, balance: b)
        g.testSet(0, .item(Item("bake", 3, .red)))
        g.testSet(1, .item(Item("bake", 3, .yellow)))
        XCTAssertTrue(g.move(from: 0, to: 1))
        XCTAssertEqual(g.piece(at: 1)?.item, Item("bake", 4, .orange))
    }

    func testColorsOnlyFromSecondLocation() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testSet(60, .generator(Generator("paint", 0)))
        g.tap(at: 60)
        XCTAssertTrue(g.state.cells.compactMap { $0?.item }.allSatisfy { $0.color == nil })
        g.testMutate { $0.locationIndex = 1 }
        g.testMutate { $0.energy = 50 }
        for _ in 0..<5 { g.tap(at: 60) }
        XCTAssertTrue(g.state.cells.compactMap { $0?.item }.contains { $0.color != nil })
    }

    func testBonusColorDoublesReward() {
        let clock = Clock()
        let g = makeGame(clock)
        var order = Order(id: 50, villager: "bun", needs: [Item("bake", 2)], coins: 10, stars: 3, xp: 0)
        order.bonusColor = .orange
        g.testMutate { $0.orders = [order] }
        g.testSet(0, .item(Item("bake", 2, .red)))
        g.testSet(5, .item(Item("bake", 2, .orange)))
        XCTAssertTrue(g.bonusReady(order))
        XCTAssertTrue(g.deliver(orderId: 50))
        XCTAssertEqual(g.state.stars, 6)
        XCTAssertNotNil(g.piece(at: 0), "красный остался, ушел оранжевый")
        XCTAssertTrue(g.events.contains(.colorBonus(id: 50)))
    }

    func testAnyColorStillDelivers() {
        let clock = Clock()
        let g = makeGame(clock)
        var order = Order(id: 51, villager: "bun", needs: [Item("bake", 2)], coins: 10, stars: 3, xp: 0)
        order.bonusColor = .green
        g.testMutate { $0.orders = [order] }
        g.testSet(0, .item(Item("bake", 2, .red)))
        XCTAssertFalse(g.bonusReady(order))
        XCTAssertTrue(g.deliver(orderId: 51))
        XCTAssertEqual(g.state.stars, 3)
    }
}
