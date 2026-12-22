import XCTest
@testable import HueCore

final class WinterTests: XCTestCase {
    private var utc: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }

    func testWindow() {
        func d(_ y: Int, _ m: Int, _ day: Int) -> Date { utc.date(from: DateComponents(year: y, month: m, day: day, hour: 12))! }
        XCTAssertNil(Winter.season(at: d(2026, 12, 25), calendar: utc))
        XCTAssertEqual(Winter.season(at: d(2026, 12, 26), calendar: utc), 2026)
        XCTAssertEqual(Winter.season(at: d(2027, 1, 12), calendar: utc), 2026)
        XCTAssertNil(Winter.season(at: d(2027, 1, 13), calendar: utc))
    }

    func testStoveMergesLightStepsAndMelt() {
        let clock = Clock()
        clock.t = Date(timeIntervalSince1970: 1_798_372_800)   // 2026-12-27 12:00 UTC
        let g = makeGame(clock)
        g.testMutate { $0.level = 5 }
        g.update()
        guard Winter.season(at: clock.t) != nil else { return }   // runner far from UTC: skip
        XCTAssertTrue(g.isWinter)
        XCTAssertTrue(g.state.cells.contains { if case .generator(let x)? = $0 { return x.chain == Winter.chain }; return false })
        // two tier-5 cocoa → tier 6 = 32 lights; 2 merges of that lift step 0 (40)
        for _ in 0..<2 {
            g.testMutate { $0.cells[0] = .item(Item(Winter.chain, 5)); $0.cells[1] = .item(Item(Winter.chain, 5)) }
            XCTAssertTrue(g.move(from: 0, to: 1))
        }
        XCTAssertGreaterThanOrEqual(g.state.winterLights, 64)
        XCTAssertEqual(g.state.winterPaid, 1)
        // after the window the cocoa melts into coins
        g.testMutate { $0.cells[5] = .item(Item(Winter.chain, 3)) }
        let coins = g.state.coins
        clock.t = Date(timeIntervalSince1970: 1_799_928_000)   // 2027-01-14
        g.update()
        XCTAssertFalse(g.state.cells.contains { $0?.item?.chain == Winter.chain })
        XCTAssertGreaterThan(g.state.coins, coins)
    }

    func testPassDoublesAndGivesHeadStart() {
        let clock = Clock()
        clock.t = Date(timeIntervalSince1970: 1_798_372_800)
        let g = makeGame(clock)
        g.testMutate { $0.level = 5 }
        g.update()
        guard g.isWinter else { return }
        XCTAssertTrue(g.grantPurchase(Winter.passProduct, transactionId: "t1"))
        XCTAssertTrue(g.state.winterPass)
        XCTAssertGreaterThanOrEqual(g.state.winterLights, Winter.passBonusLights)
        XCTAssertGreaterThanOrEqual(g.state.winterPaid, 3)
    }

    func testPassIsPaidBackInGemsWhenItCannotPayOff() {
        let clock = Clock()
        clock.t = Date(timeIntervalSince1970: 1_798_372_800)
        let g = makeGame(clock)
        g.testMutate { $0.level = 5 }
        g.update()
        guard g.isWinter, let end = g.winterEnds else { return }
        XCTAssertTrue(g.winterPassOnSale)
        XCTAssertTrue(g.grantPurchase(Winter.passProduct, transactionId: "t1"))
        XCTAssertFalse(g.winterPassOnSale)
        // a second purchase (another device) is paid back in gems
        let gems = g.state.gems
        g.grantWinterPass()
        XCTAssertEqual(g.state.gems, gems + Winter.passRefundGems)
        // no pass on the shelf in the last 48 hours
        g.testMutate { $0.winterPass = false }
        clock.t = end.addingTimeInterval(-47 * 3600)
        if g.isWinter { XCTAssertFalse(g.winterPassOnSale) }
    }

    func testAllStepsGiveSkin() {
        let clock = Clock()
        clock.t = Date(timeIntervalSince1970: 1_798_372_800)
        let g = makeGame(clock)
        g.testMutate { $0.level = 5 }
        g.update()
        guard g.isWinter else { return }
        g.addWinterLights(Winter.steps.last!)
        XCTAssertEqual(g.state.winterPaid, Winter.steps.count)
        XCTAssertTrue(g.state.purchased.contains("skin_" + Winter.skin))
    }

    func testBonusStepsAfterTheTop() {
        XCTAssertEqual(Winter.tailNeed(0), 5300)
        XCTAssertEqual(Winter.rewards(step: 9).count, 2)
        XCTAssertEqual(Winter.rewards(step: 10), [.chest(.energy, 1), .gems(10)])
        XCTAssertEqual(Winter.rewards(step: 25), Winter.rewards(step: 10))
    }
}
