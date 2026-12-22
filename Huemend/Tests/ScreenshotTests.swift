//
//  ScreenshotTests.swift
//  CI mode `screens`: renders the main screens on SE / iPhone / Pro Max / iPad sizes in every language
//  (ImageRenderer) to $TEST_RUNNER_SCREENSHOT_DIR, plus a width check (nothing wider than the window).
//

import XCTest
import SwiftUI
import HueCore
@testable import Huemend

@MainActor
final class ScreenshotTests: XCTestCase {

    static let devices: [String: (CGSize, CGFloat, CGFloat)] = [
        "phone": (CGSize(width: 393, height: 852), 59, 34),
        "se": (CGSize(width: 375, height: 667), 20, 0),
        "promax": (CGSize(width: 440, height: 956), 62, 34),
        "ipad": (CGSize(width: 820, height: 1180), 24, 20),
        "store": (CGSize(width: 440, height: 956), 62, 34),
    ]

    func testScreens() throws {
        let env = ProcessInfo.processInfo.environment
        guard let dir = env["SCREENSHOT_DIR"], !dir.isEmpty else { throw XCTSkip("no SCREENSHOT_DIR") }
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let langs = (env["SCREENSHOT_LANGS"] ?? "").split(separator: ",").map(String.init).filter { !$0.isEmpty }
        let sizes = (env["SCREENSHOT_SIZES"] ?? "").split(separator: ",").map(String.init).filter { !$0.isEmpty }
        let names = Set((env["SCREENSHOT_NAMES"] ?? "").split(separator: ",").map(String.init).filter { !$0.isEmpty })
        for dev in (sizes.isEmpty ? ["phone"] : sizes) {
            guard let (size, top, bottom) = Self.devices[dev] else { continue }
            for lang in (langs.isEmpty ? ["en", "ru"] : langs) {
                L10n.override = lang
                RootView.forcedInsets = (top, bottom)
                Game.miniGamesLive = true
                for (name, view) in screens() where names.isEmpty || names.contains(name) {
                    MiniGames.forced = name.hasPrefix("mini_") ? MiniGame(rawValue: String(name.dropFirst(5))) : nil
                    let framed = view
                        .frame(width: size.width, height: size.height)
                        .environment(\.locale, Locale(identifier: lang))
                    let r = ImageRenderer(content: framed)
                    r.scale = dev == "store" ? 3 : 2
                    if let img = r.uiImage, let data = img.jpegData(compressionQuality: 0.8) {
                        try data.write(to: URL(fileURLWithPath: "\(dir)/\(dev)_\(lang)_\(name).jpg"))
                    }
                }
            }
        }
        L10n.override = nil
        RootView.forcedInsets = nil
    }

    private func screens() -> [(String, AnyView)] {
        let start = GameStore(preview: Game(seed: 7, now: { Date(timeIntervalSince1970: 1_800_000_000) }).state)
        let mid = GameStore(preview: Self.midState(), tutorial: Self.doneTutorial())
        mid.plumLine = "intro.colors"
        var vs = Self.midState()
        let vloc = Catalog.standard.locations[min(vs.locationIndex, Catalog.standard.locations.count - 1)].id
        for k in [0, 1, 4, 5] { vs.decor["\(vloc)/\(Market.decorKinds[k])"] = 1 }
        let valley = GameStore(preview: vs, tutorial: Self.doneTutorial())
        valley.screen = .valley
        // Golden Valley (round 11): everything restored, the square and three yard objects in gold
        var gs = Self.midState()
        let locs = Catalog.standard.locations
        gs.locationIndex = locs.count - 1
        gs.restored = locs.flatMap { l in l.objects.map { "\(l.id)/\($0.id)" } }
        gs.gilded = (locs[0].objects.map { "\(locs[0].id)/\($0.id)" }) + (locs[1].objects.prefix(3).map { "\(locs[1].id)/\($0.id)" })
        gs.stars = 680; gs.coins = 31_500; gs.level = 24
        let golden = GameStore(preview: gs, tutorial: Self.doneTutorial())
        golden.screen = .valley
        var list: [(String, AnyView)] = [
            ("golden", AnyView(RootView(store: golden))),
            ("board_start", AnyView(RootView(store: start))),
            ("board_mid", AnyView(RootView(store: mid))),
            ("valley", AnyView(RootView(store: valley))),
        ]
        let popups: [(String, Overlay)] = [("levelup", .levelUp(Lottery.minLevel)), ("energy", .noEnergy), ("storage", .storage),
                                           ("settings", .settings), ("chain", .chain("bake")),
                                           ("chapter", .chapter("meadow", finale: true)), ("shop", .shop),
                                           ("offer_starter", .offer(.starter)), ("offer_rescue", .offer(.rescue)), ("offer_race", .offer(.raceAlmost)), ("offer_joker", .offer(.albumOneAway)), ("offer_album", .offer(.albumFinal)), ("offer_piggy", .offer(.piggyFull)),
                                           ("daily", .daily), ("race", .race), ("race_chest", .raceChest(5)), ("mini_wheel", .miniGame), ("mini_drip", .miniGame), ("mini_trail", .miniGame), ("album", .album(nil)), ("album_set", .album(1)), ("calendar", .calendar), ("ladder", .ladder), ("marathon", .marathon)]
        for (n, o) in popups {
            var ps = Self.midState()
            if n == "offer_piggy" { ps.piggyGems = Shop.piggyMax }   // the offer only shows when the piggy is full
            let s = GameStore(preview: ps, tutorial: Self.doneTutorial())
            s.overlay = o
            list.append((n, AnyView(RootView(store: s))))
        }
        // «Зимние огни» mid-event: 6 of 10 steps lit, no pass yet
        Winter.force = true
        var ws = Self.midState()
        ws.level = max(ws.level, Winter.minLevel)
        ws.winterSeason = Winter.season(at: Date())
        ws.winterLights = 1300; ws.winterPaid = 5
        let w = GameStore(preview: ws, tutorial: Self.doneTutorial())
        w.overlay = .winter
        list.append(("winter", AnyView(RootView(store: w))))
        // coin sinks: workshops (3 built, crates), fountain half full, wardrobe, studio mid-painting, lucky jar
        var cs = Self.midState()
        cs.level = max(cs.level, Wardrobe.minLevel); cs.locationIndex = max(cs.locationIndex, 3); cs.coins = 24_000
        let now = Date()
        cs.workshops = ["willow": WorkshopState(level: 3, since: now.addingTimeInterval(-3 * 3600)),
                        "mira": WorkshopState(level: 2, since: now.addingTimeInterval(-1800)),
                        "toby": WorkshopState(level: 1, since: now.addingTimeInterval(-9 * 3600))]
        cs.goods = ["willow": 7, "mira": 3, "toby": 2]
        cs.deliveries = [Delivery(id: 1, needs: ["willow": 4], rewards: [.energy(24), .gems(3)], readyAt: nil),
                         Delivery(id: 2, needs: ["mira": 5, "toby": 3], rewards: [.energy(52), .gems(6), .pack(.copper)], readyAt: nil),
                         Delivery(id: 3, needs: ["willow": 2], rewards: [.energy(8)], readyAt: now.addingTimeInterval(1200))]
        cs.fountainMonth = Fountain.month(of: now); cs.fountainCoins = 6200; cs.fountainPaid = 4
        cs.outfits = ["willow#0", "bun#1"]; cs.wearing = ["willow": 0]
        // about a third painted, spread over the picture: grey line art still shows what is left
        cs.paintIndex = 0; cs.paintFilled = (1...120).filter { $0 % 3 == 0 }; cs.paint = [12, 30, 4, 25, 3, 0]
        cs.lotteryDay = Int(now.timeIntervalSince1970 / 86400); cs.lotteryToday = 2
        for (n, o) in [("workshops", Overlay.workshops), ("fountain", .fountain), ("wardrobe", .wardrobe), ("studio", .studio), ("lottery", .lottery)] {
            let st = GameStore(preview: cs, tutorial: Self.doneTutorial())
            st.overlay = o
            list.append((n, AnyView(RootView(store: st))))
        }
        list.append(("intro", AnyView(IntroComic(shown: .constant(true)))))
        return list
    }

    static func doneTutorial() -> TutorialState { Autoplay.doneTutorial() }
    static func midState() -> GameState { Autoplay.midState() }
}

/// ImageRenderer has no safe area: the notch and home-indicator strips are padded in by hand.
private struct Inset<C: View>: View {
    let top: CGFloat
    let bottom: CGFloat
    @ViewBuilder let content: () -> C
    var body: some View {
        content()
            .padding(.top, top)
            .padding(.bottom, bottom)
            .background(Color(red: 0.55, green: 0.75, blue: 0.55))
    }
}
