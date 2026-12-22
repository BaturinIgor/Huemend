//
//  Autoplay.swift
//  CI mode `motion`: launched with -autoplay the app plays by itself for a couple of minutes on a busy
//  board (taps generators, merges, delivers, opens the race, the mini-game and a pack) while CI records
//  the simulator screen. Every second it prints frame pacing and CPU so reviewers see smoothness, not
//  just still screenshots. The preset state is shared with the screenshot tests.
//

import SwiftUI
import QuartzCore
import HueCore

enum Autoplay {
    static let on = ProcessInfo.processInfo.arguments.contains("-autoplay")
    static let playNotice = Notification.Name("autoplay.play")

    /// Before the store loads: a preset save, the intro already seen.
    static func prepare() {
        guard on else { return }
        var s = midState()
        s.energy = 900; s.brushes = 40
        s.race = RaceState(index: 1, endsAt: Date().addingTimeInterval(30 * 3600))
        s.race?.points = 1150; s.race?.stepsGiven = 5
        if let d = try? s.encoded() { UserDefaults.standard.set(d, forKey: "huemend.state.v1") }
        if let d = try? JSONEncoder().encode(doneTutorial()) { UserDefaults.standard.set(d, forKey: "huemend.tutorial.v1") }
        UserDefaults.standard.set(true, forKey: "introSeen")
    }

    @MainActor static func start(_ store: GameStore) {
        guard on else { return }
        Meter.shared.start()
        var t = 0
        Timer.scheduledTimer(withTimeInterval: 0.7, repeats: true) { timer in
            t += 1
            let n = t
            if n > 200 { timer.invalidate(); Meter.shared.stop(); return }
            Task { @MainActor in step(store, n) }
        }
    }

    /// Script: the board most of the time, a visit to every new screen on the way.
    @MainActor private static func step(_ store: GameStore, _ t: Int) {
        let scene: String
        switch t {
        case 40: store.overlay = nil; store.present(.race); scene = "race"
        case 46: store.overlay = nil; scene = "board"
        case 60: store.present(.miniGame); scene = "mini"
        case 62, 70: NotificationCenter.default.post(name: playNotice, object: nil); scene = "mini"
        case 78: store.overlay = nil; scene = "board"
        case 90: store.present(.album(nil)); scene = "album"
        case 92: NotificationCenter.default.post(name: playNotice, object: nil); scene = "album"
        case 102: store.overlay = nil; scene = "board"
        case 115: store.screen = .valley; scene = "valley"
        case 125: store.screen = .board; scene = "board"
        case 140: store.present(.daily); scene = "daily"
        case 145: store.overlay = nil; scene = "board"
        default:
            scene = Meter.shared.scene
            if (40..<46).contains(t) || (60..<78).contains(t) || (90..<102).contains(t) || (115..<125).contains(t) || (140..<145).contains(t) { break }
            // a popup that came by itself (level up, chest...) stays 2 s, then goes
            if store.overlay != nil {
                if t % 3 == 0 { store.overlay = nil }
                break
            }
            if let o = store.state.orders.first(where: { store.game.canDeliver($0) }) {
                store.deliver(o)
            } else {
                let pair = store.findPair()
                if pair.count == 2 {
                    store.move(pair[0], pair[1])
                } else if let g = store.state.cells.firstIndex(where: { if case .generator? = $0 { return true }; return false }) {
                    store.tap(g)
                }
            }
        }
        Meter.shared.scene = scene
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
        s.level = 10; s.xp = 120; s.stars = 14; s.coins = 2450; s.gems = 85; s.energy = 64; s.piggyGems = 120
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
        // one quick order (a single low piece), so the screenshots show its ribbon
        s.bestTier = ["paint": 8, "flower": 6, "bake": 6]
        if s.orders.count > 1 {
            let o = s.orders[1]
            s.orders[1] = Order(id: o.id, villager: o.villager, needs: [Item("flower", 2, nil)], coins: 12, stars: 2, xp: 4)
        }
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
        // believable timed states for the store shots: marathon mid-way, ladder period running
        let today = Int(floor(now.timeIntervalSince1970 / 86400))
        s.marathonDay = today; s.marathonEnds = Date().addingTimeInterval(3 * 3600 + 1240); s.marathonSpent = 260; s.marathonPaid = 2
        s.ladderDay = Int(floor(Date().timeIntervalSince1970 / 86400)) / 3; s.ladderStep = 1
        s.quests = [q1, q2, q3]; s.questDay = Int(floor(now.timeIntervalSince1970 / 86400)); s.questStreak = 2
        return s
    }
}

/// Frame pacing (CADisplayLink) and CPU of this process, printed once a second as `MOTION {json}`.
final class Meter: NSObject {
    static let shared = Meter()
    var scene = "board"
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var frames = 0, hitches = 0
    private var worst: CFTimeInterval = 0
    private var second: CFTimeInterval = 0
    private var cpuLast: Double = 0

    func start() {
        link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link?.add(to: .main, forMode: .common)
        cpuLast = Self.cpuSeconds()
    }

    func stop() { link?.invalidate(); print("MOTION_END"); fflush(stdout) }

    @objc private func frame(_ l: CADisplayLink) {
        let now = l.timestamp
        if last > 0 {
            let dt = now - last
            frames += 1
            worst = max(worst, dt)
            if dt > (l.targetTimestamp - l.timestamp) * 1.5 + 0.004 && dt > 0.025 { hitches += 1 }
        }
        last = now
        if second == 0 { second = now }
        if now - second >= 1 {
            let cpu = Self.cpuSeconds()
            let pct = (cpu - cpuLast) / (now - second) * 100
            cpuLast = cpu
            print(String(format: "MOTION {\"scene\":\"%@\",\"fps\":%d,\"hitches\":%d,\"worst_ms\":%.0f,\"cpu\":%.0f}", scene, frames, hitches, worst * 1000, pct))
            fflush(stdout)
            frames = 0; hitches = 0; worst = 0; second = now
        }
    }

    /// User + system CPU time of all threads of this process.
    static func cpuSeconds() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1e6
    }
}
