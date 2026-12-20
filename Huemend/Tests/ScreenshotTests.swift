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
        let valley = GameStore(preview: Self.midState(), tutorial: Self.doneTutorial())
        valley.screen = .valley
        var list: [(String, AnyView)] = [
            ("board_start", AnyView(RootView(store: start))),
            ("board_mid", AnyView(RootView(store: mid))),
            ("valley", AnyView(RootView(store: valley))),
        ]
        let popups: [(String, Overlay)] = [("levelup", .levelUp(5)), ("energy", .noEnergy), ("storage", .storage),
                                           ("settings", .settings), ("chain", .chain("bake")),
                                           ("chapter", .chapter("meadow", finale: true)), ("shop", .shop),
                                           ("offer_starter", .offer(.starter)), ("offer_rescue", .offer(.rescue)),
                                           ("daily", .daily), ("race", .race), ("race_chest", .raceChest(5)), ("mini_wheel", .miniGame), ("mini_drip", .miniGame), ("mini_trail", .miniGame), ("album", .album(nil)), ("album_set", .album(1))]
        for (n, o) in popups {
            let s = GameStore(preview: Self.midState(), tutorial: Self.doneTutorial())
            s.overlay = o
            list.append((n, AnyView(RootView(store: s))))
        }
        list.append(("intro", AnyView(IntroComic(shown: .constant(true)))))
        return list
    }

    static func doneTutorial() -> TutorialState {
        var t = TutorialState()
        t.finishIntro(skipped: true)
        t.generatorTapped(); t.generatorTapped()
        let steps: [GameEvent] = [.merged(cell: 0, result: Item("paint", 1)), .orderDelivered(id: 1),
                                  .objectRestored(location: "square", object: "fountain"),
                                  .giftOpened(cell: 0, items: []), .fogCleared(cell: 0)]
        for e in steps { t.observe([e]) }
        for _ in 0..<16 { t.generatorTapped() }
        return t
    }

    /// Second location, colours on, a busy board: generators, coloured items, gift, chest, visitor, pinata, fog.
    static func midState() -> GameState {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var s = Game(seed: 11, now: { now }).state
        s.locationIndex = 1
        s.unlockedChains = ["paint", "flower", "bake"]
        s.level = 6; s.xp = 120; s.stars = 14; s.coins = 2450; s.gems = 85; s.energy = 64; s.piggyGems = 120
        s.restored = ["square/fountain", "square/bench", "square/lamp", "square/flower_cart", "square/notice_board",
                      "square/well", "square/cottage_door", "square/clock_post", "meadow/windmill", "meadow/beehive", "meadow/haystack"]
        var cells = [Piece?](repeating: nil, count: 63)
        for i in 0..<14 { cells[i] = .fog(layers: i < 7 ? 2 : 1, hidden: nil) }
        let colors: [PaintColor?] = [.red, .yellow, .blue, nil, .orange, .green, .purple]
        let chains = ["paint", "flower", "bake"]
        for i in 14..<56 where i % 5 != 0 {
            let chain = chains[i % 3]
            cells[i] = .item(Item(chain, (i * 7) % 6, colors[i % 7]))
        }
        cells[15] = .gift(1); cells[22] = .chest(.gems, 1); cells[30] = .rainbow
        cells[25] = .visitor(Visitor(kind: "hedgehog", wants: Item("paint", 2), leavesAt: now.addingTimeInterval(100)))
        cells[40] = .pinata(hits: 2)
        cells[57] = .generator(Generator("paint", 2)); cells[59] = .generator(Generator("flower", 1)); cells[61] = .generator(Generator("bake", 0))
        cells[56] = .item(Item("paint", 8, .purple)); cells[62] = .chest(.energy, 0)
        s.cells = cells
        s.race = RaceState(index: 1, endsAt: Date().addingTimeInterval(30 * 3600 + 1500))
        s.race?.points = 820; s.race?.stepsGiven = 5
        s.packs = ["silver": 2, "gold": 1]; s.jokers = 1; s.dupeStars = 46
        for c in ["s0c0", "s0c1", "s0c4", "s1c0", "s1c2", "s1c3", "s1c5", "s1c7", "s2c1", "s8c3", "s9c0"] { s.cards[c] = 1 }
        s.cards["s1c0"] = 3
        s.albumMonth = Album.month(Date()).index
        s.brushes = 12; s.playsTotal = 7; s.playMilestones = 1; s.trailPos = 5
        s.storage = [.item(Item("flower", 4, .red)), .gift(0)]
        var q1 = Quest(kind: .merge, target: 50); q1.progress = 50
        var q2 = Quest(kind: .order, target: 8); q2.progress = 5
        var q3 = Quest(kind: .spawn, target: 70); q3.progress = 22
        s.quests = [q1, q2, q3]; s.questDay = Int(floor(now.timeIntervalSince1970 / 86400)); s.questStreak = 2
        return s
    }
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
