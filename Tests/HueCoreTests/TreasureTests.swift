import XCTest
@testable import HueCore

final class TreasureTests: XCTestCase {
    func testTreasuresNeverInNormalPacks() {
        let g = makeGame(Clock()); g.update()
        g.testMutate { $0.packs = ["copper": 100, "silver": 100, "gold": 100, "diamond": 100] }
        for k in PackKind.allCases { for _ in 0..<100 { _ = g.openPack(k) } }
        XCTAssertEqual(g.treasureProgress, 0, "сокровища только из особого конверта")
    }

    func testTreasurePackGivesOneTreasureAndPity() {
        let g = makeGame(Clock()); g.update()
        g.giveTreasurePack(count: 12)
        var sinceDiamond = 0
        for _ in 0..<12 {
            let d = g.openTreasurePack()
            XCTAssertEqual(d.count, 1 + Album.treasurePackExtra)
            XCTAssertNotNil(Album.rarity(ofTreasure: d[0].id))
            sinceDiamond = Album.rarity(ofTreasure: d[0].id) == .diamond ? 0 : sinceDiamond + 1
            XCTAssertLessThan(sinceDiamond, Album.treasureDiamondPity)
        }
        XCTAssertTrue(g.openTreasurePack().isEmpty)
    }

    func testAllTreasuresPayOnce() {
        let g = makeGame(Clock()); g.update()
        g.giveTreasurePack(count: 40)
        for _ in 0..<40 { _ = g.openTreasurePack() }
        XCTAssertEqual(g.treasureProgress, Album.treasures.count)
        XCTAssertTrue(g.state.treasureClaimed)
        XCTAssertEqual(Album.allCards.count, 108, "12 наборов не меняются")
    }
}
