import XCTest
@testable import HueCore

final class MigrationTests: XCTestCase {
    func testOldSaveMissingFieldsKeepsProgress() throws {
        let g = Game(seed: 3)
        g.state.coins = 777
        g.state.stars = 42
        var obj = try JSONSerialization.jsonObject(with: g.state.encoded()) as! [String: Any]
        obj.removeValue(forKey: "piggyGems")
        obj.removeValue(forKey: "offerShownAt")
        obj["someFutureKey"] = 5
        let s = try GameState.decoded(JSONSerialization.data(withJSONObject: obj))
        XCTAssertEqual(s.coins, 777)
        XCTAssertEqual(s.stars, 42)
        XCTAssertEqual(s.piggyGems, 0)
    }

    func testWrongTypeFieldDropsOnlyThatField() throws {
        let g = Game(seed: 4)
        g.state.gems = 99
        var obj = try JSONSerialization.jsonObject(with: g.state.encoded()) as! [String: Any]
        obj["piggyGems"] = "oops"
        let s = try GameState.decoded(JSONSerialization.data(withJSONObject: obj))
        XCTAssertEqual(s.gems, 99)
    }
}
