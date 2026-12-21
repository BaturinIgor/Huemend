import XCTest
@testable import HueCore

final class SinkTests: XCTestCase {
    func testSecondBigOrderForGemsOnceADayAfterTheFirstIsDelivered() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.level = 6; $0.gems = 500 }
        g.refillOrders()
        // today's own big order is still waiting: nothing to buy yet
        XCTAssertTrue(g.state.orders.contains { $0.bigOfDay })
        XCTAssertFalse(g.extraBigOrderAvailable)
        XCTAssertFalse(g.buyExtraBigOrder())
        g.testMutate { $0.orders.removeAll { $0.bigOfDay } }
        XCTAssertTrue(g.extraBigOrderAvailable)
        XCTAssertTrue(g.buyExtraBigOrder())
        XCTAssertEqual(g.state.gems, 500 - g.extraBigOrderPrice)
        let big = g.state.orders.first!
        XCTAssertTrue(big.bigOfDay)
        // paid with gems, so the card gives no gems back
        XCTAssertFalse((big.extras ?? []).contains { if case .gems = $0 { return true }; return false })
        // one a day
        g.testMutate { $0.orders.removeAll { $0.bigOfDay } }
        XCTAssertFalse(g.extraBigOrderAvailable)
        XCTAssertFalse(g.buyExtraBigOrder())
        // the next day: first the day's own big order, then one more for gems
        clock.advance(86400)
        g.refillOrders()
        XCTAssertTrue(g.state.orders.contains { $0.bigOfDay })
        g.testMutate { $0.orders.removeAll { $0.bigOfDay } }
        XCTAssertTrue(g.extraBigOrderAvailable)
        // a clock moved back sells nothing more
        XCTAssertTrue(g.buyExtraBigOrder())
        g.testMutate { $0.orders.removeAll { $0.bigOfDay } }
        clock.advance(-86400)
        XCTAssertFalse(g.extraBigOrderAvailable)
    }

    func testSecondBigOrderNeedsLevelAndGems() {
        let clock = Clock()
        let g = makeGame(clock)
        g.testMutate { $0.level = 5; $0.gems = 500 }
        g.refillOrders()
        g.testMutate { $0.orders.removeAll { $0.bigOfDay } }
        XCTAssertFalse(g.extraBigOrderAvailable)
        g.testMutate { $0.level = 6; $0.gems = g.extraBigOrderPrice - 1 }
        XCTAssertTrue(g.extraBigOrderAvailable)
        XCTAssertFalse(g.buyExtraBigOrder())
        XCTAssertEqual(g.state.gems, g.extraBigOrderPrice - 1)
    }
}
