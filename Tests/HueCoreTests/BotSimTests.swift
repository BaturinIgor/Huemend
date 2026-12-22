import XCTest
import Foundation
@testable import HueCore

// Bots of different skill, habits and wallets play the real rules for weeks of game time.
// The report shows where each type slows down, what energy, coins and gems they get and spend,
// and when a reason to pay appears. Run: HUE_SIM=1 swift test -c release -Xswiftc -enable-testing --filter BotSimTests

enum BotSkill: Int { case novice = 0, regular, strong, expert }
enum BotSpend: String { case none, minnow, dolphin, whale }

struct BotProfile {
    let name: String
    let skill: BotSkill
    /// Visits a day and the longest a visit lasts, minutes.
    let sessions: Int
    let minutes: Double
    let ads: Bool
    /// How many of the day's "energy for coins" offers the bot takes (0...3).
    let coinEnergy: Int
    /// Spends free gems on energy.
    let gemsForEnergy: Bool
    let spend: BotSpend

    static let all: [BotProfile] = [
        BotProfile(name: "новичок, 2×5 мин, без рекламы", skill: .novice, sessions: 2, minutes: 5, ads: false, coinEnergy: 0, gemsForEnergy: false, spend: .none),
        BotProfile(name: "новичок, 3×8 мин, реклама", skill: .novice, sessions: 3, minutes: 8, ads: true, coinEnergy: 1, gemsForEnergy: true, spend: .none),
        BotProfile(name: "обычный, 3×10 мин, копит, без рекламы", skill: .regular, sessions: 3, minutes: 10, ads: false, coinEnergy: 0, gemsForEnergy: false, spend: .none),
        BotProfile(name: "обычный, 4×10 мин, реклама", skill: .regular, sessions: 4, minutes: 10, ads: true, coinEnergy: 1, gemsForEnergy: true, spend: .none),
        BotProfile(name: "сильный, 6×15 мин, всё бесплатное", skill: .strong, sessions: 6, minutes: 15, ads: true, coinEnergy: 2, gemsForEnergy: true, spend: .none),
        BotProfile(name: "эксперт, 8×25 мин, всё бесплатное", skill: .expert, sessions: 8, minutes: 25, ads: true, coinEnergy: 3, gemsForEnergy: true, spend: .none),
        BotProfile(name: "новичок, 3×10 мин, платит средне", skill: .novice, sessions: 3, minutes: 10, ads: true, coinEnergy: 1, gemsForEnergy: true, spend: .dolphin),
        BotProfile(name: "обычный, 4×10 мин, платит мало", skill: .regular, sessions: 4, minutes: 10, ads: true, coinEnergy: 1, gemsForEnergy: true, spend: .minnow),
        BotProfile(name: "сильный, 6×15 мин, платит средне", skill: .strong, sessions: 6, minutes: 15, ads: true, coinEnergy: 2, gemsForEnergy: true, spend: .dolphin),
        BotProfile(name: "эксперт, 8×25 мин, платит много", skill: .expert, sessions: 8, minutes: 25, ads: false, coinEnergy: 3, gemsForEnergy: true, spend: .whale),
    ]
}

struct BotLedger {
    var energyIn: [String: Int] = [:]
    var energySpent = 0
    var coinsIn: [String: Int] = [:]
    var coinsOut: [String: Int] = [:]
    var gemsIn: [String: Int] = [:]
    var gemsOut: [String: Int] = [:]
    var dollars = 0.0
    var purchases: [String: Int] = [:]
    var sessions = 0
    var walls = 0
    var wallMinutes = 0.0
    var shortSessions = 0
    var timeouts = 0
    var jams = 0
    var jamSells = 0
    var minutes = 0.0
    var zeroOrderDays = 0
    /// Item value (1 = one first-tier item = one tap) that appeared on the board, by where it came from.
    var valueIn: [String: Int] = [:]
    var valueOut: [String: Int] = [:]
    /// Energy inside new energy chests, by where the chest came from.
    var chestIn: [String: Int] = [:]
    var starsIn: [String: Int] = [:]
    var taps: [String: Int] = [:]
    var frenzies = 0
    var energyPeak = 0
    /// Steps reached in every finished race.
    var raceSteps: [Int] = []
}

struct BotSnap {
    var level = 0
    var location = 0
    var objects = 0
    var gilded = 0
    var orders = 0
    var openCells = 0
    var coins = 0
    var gems = 0
    var winterSteps = 0
    var winterLights = 0
    var ledger = BotLedger()
}

private struct BoardView {
    var kinds: [String: [Int]] = [:]
    var itemAt: [Int: Item] = [:]
    var gens: [(cell: Int, gen: Generator)] = []
    var gifts: [Int: [Int]] = [:]
    var chests: [(cell: Int, kind: ChestKind, tier: Int)] = []
    var rainbows: [Int] = []
    var ice: [(cell: Int, item: Item)] = []
    var softFog: Set<Int> = []
    var visitors: [(cell: Int, wants: Item)] = []
    var empty = 0
}

final class Bot {
    static let prices: [String: Double] = [
        "starter": 1.99, "rescue": 0.99, "chapter_push": 1.99, "level_push": 0.99, "piggy": 2.99,
        "gems_1": 0.99, "gems_2": 4.99, "gems_3": 9.99, "gems_4": 19.99, "gems_5": 49.99, "gems_6": 99.99,
        "race_push": 1.99, "joker": 1.99, "pack_diamond": 4.99, "album_bundle": 9.99,
        "ladder_1": 0.99, "ladder_2": 1.99, "ladder_3": 4.99, "one_plus": 2.99
    ]
    /// Chance to take an offer when it is shown, by wallet.
    static let offerChance: [BotSpend: [Offer.Reason: Double]] = [
        .minnow: [.starter: 0.6, .rescue: 0.15, .chapterAlmost: 0.15, .levelAlmost: 0.1, .piggyFull: 0.3, .raceAlmost: 0.05, .albumOneAway: 0.05, .albumFinal: 0.02],
        .dolphin: [.starter: 0.9, .rescue: 0.4, .chapterAlmost: 0.5, .levelAlmost: 0.3, .piggyFull: 0.8, .raceAlmost: 0.3, .albumOneAway: 0.3, .albumFinal: 0.3],
        .whale: [.starter: 1, .rescue: 0.9, .chapterAlmost: 0.9, .levelAlmost: 0.8, .piggyFull: 1, .raceAlmost: 0.8, .albumOneAway: 0.8, .albumFinal: 0.8]
    ]
    static let ladderChance: [BotSpend: [Double]] = [.minnow: [0.25, 0.05, 0], .dolphin: [0.8, 0.5, 0.2], .whale: [1, 1, 0.9]]
    /// Money a bot of this wallet is ready to spend in 30 days.
    static let budget: [BotSpend: Double] = [.none: 0, .minnow: 8, .dolphin: 45, .whale: 500]

    let p: BotProfile
    let clock: Clock
    let g: Game
    var rng: SplitMix64
    var L = BotLedger()
    var day = 0
    var firstOffer: [String: Int] = [:]
    var offersShown: [String: Int] = [:]
    var levelDay: [Int: Int] = [:]
    var locationDay: [Int: Int] = [:]
    var finishedDay: Int?
    private var lastBlock = ""
    private var txn = 0
    private var ladderAsked: Set<String> = []
    private var ordersAtDayStart = 0

    init(_ profile: BotProfile, seed: UInt64, start: Date, catalog: Catalog = .standard, balance: Balance = Balance()) {
        p = profile
        let c = Clock()
        c.t = start
        clock = c
        rng = SplitMix64(seed: seed &* 7919 &+ 13)
        g = Game(catalog: catalog, balance: balance, seed: seed, now: { c.t })
    }

    func roll() -> Double { Double.random(in: 0..<1, using: &rng) }

    var mistake: Double { [0.25, 0.1, 0.03, 0.0][p.skill.rawValue] }
    var moveCost: Double { [2.2, 1.5, 1.1, 0.8][p.skill.rawValue] }

    // MARK: accounting

    func regen(full: Bool = false) {
        let e = g.state.energy
        // every tap and move ticks the game itself; between them only the energy clock matters
        if full { g.update() } else { g.refreshEnergy() }
        let d = g.state.energy - e
        if d > 0 { L.energyIn["regen", default: 0] += d }
    }

    /// Value of the items in sight, energy inside energy chests in sight, locked cells.
    private func boardTotals() -> (value: Int, chest: Int, fog: Int) {
        var value = 0, chest = 0, fog = 0
        for c in g.state.cells {
            switch c {
            case .item(let i)?: value += i.value
            case .chest(.energy, let t)?: chest += Game.chestAmount(.energy, tier: t)
            case .fog?: fog += 1
            default: break
            }
        }
        for c in g.state.storage {
            switch c {
            case .item(let i): value += i.value
            case .chest(.energy, let t): chest += Game.chestAmount(.energy, tier: t)
            default: break
            }
        }
        return (value, chest, fog)
    }

    var seenRace: RaceState?

    @discardableResult
    func act(_ label: String, _ cost: Double, _ body: () -> Bool) -> Bool {
        let e = g.state.energy, c = g.state.coins, m = g.state.gems, lvl = g.state.level
        let b0 = boardTotals(), wasFrenzy = g.isFrenzy
        let ok = body()
        let b1 = boardTotals()
        var source = label
        if label == "генераторы" {
            source = g.state.energy < e ? "генераторы за энергию" : wasFrenzy ? "генераторы в раже" : "генераторы, бесплатный тап"
            if ok { L.taps[source, default: 0] += 1 }
        } else if b1.fog < b0.fog {
            source = "лёд и ящики"
        } else if label == "поле" {
            source = "слияния (удача, радуга)"
        }
        if b1.value > b0.value { L.valueIn[source, default: 0] += b1.value - b0.value }
        else if b1.value < b0.value { L.valueOut[label, default: 0] += b0.value - b1.value }
        if b1.chest > b0.chest { L.chestIn[label == "поле" ? "слияние сундуков" : source, default: 0] += b1.chest - b0.chest }
        if !wasFrenzy, g.isFrenzy { L.frenzies += 1 }
        if let cur = g.state.race {
            if let old = seenRace, old.index != cur.index { L.raceSteps.append(old.stepsGiven) }
            seenRace = cur
        }
        if g.state.energy > L.energyPeak { L.energyPeak = g.state.energy }
        var de = g.state.energy - e
        let dc = g.state.coins - c
        var dm = g.state.gems - m
        let ups = g.state.level - lvl
        if ups > 0 {
            for l in (lvl + 1)...g.state.level where levelDay[l] == nil { levelDay[l] = day }
            let le = ups * g.balance.levelUpEnergy, lg = ups * g.balance.levelUpGems
            L.energyIn["levelup", default: 0] += le
            L.gemsIn["levelup", default: 0] += lg
            de -= le
            dm -= lg
        }
        if de > 0 { L.energyIn[label, default: 0] += de } else if de < 0 { L.energySpent -= de }
        if dc > 0 { L.coinsIn[label, default: 0] += dc } else if dc < 0 { L.coinsOut[label, default: 0] -= dc }
        if dm > 0 { L.gemsIn[label, default: 0] += dm } else if dm < 0 { L.gemsOut[label, default: 0] -= dm }
        clock.advance(cost)
        regen()
        return ok
    }

    // MARK: board

    private func scan() -> BoardView {
        var v = BoardView()
        for k in g.state.cells.indices {
            switch g.state.cells[k] {
            case nil:
                v.empty += 1
            case .item(let i)?:
                v.itemAt[k] = i
                v.kinds[i.key, default: []].append(k)
            case .generator(let x)?:
                v.gens.append((k, x))
            case .gift(let t)?:
                v.gifts[t, default: []].append(k)
            case .chest(let kind, let t)?:
                v.chests.append((k, kind, t))
            case .rainbow?:
                v.rainbows.append(k)
            case .fog(let layers, let hidden)?:
                if g.boxLevel(k) == nil {
                    v.softFog.insert(k)
                    if layers == 1, case .item(let y)? = hidden { v.ice.append((k, y)) }
                }
            case .pinata?:
                v.softFog.insert(k)
            case .visitor(let vis)?:
                v.visitors.append((k, vis.wants))
            case .bubble?:
                break
            }
        }
        return v
    }

    private func fogNeighbors(_ cell: Int, _ v: BoardView) -> Int {
        g.neighbors(of: cell).filter { v.softFog.contains($0) }.count
    }

    // MARK: one action

    /// Does the best next thing. false = nothing possible (lastBlock says why).
    private func step() -> Bool {
        // orders first: they pay
        for o in g.state.orders where g.canDeliver(o) {
            let before = g.state.passPoints
            let ok = act("заказы", 2.0) { g.deliver(orderId: o.id) }
            let got = g.state.passPoints - before
            if got > 0 {
                L.starsIn[o.bigOfDay ? "большой заказ дня" : "обычные заказы", default: 0] += min(got, o.stars)
                if got > o.stars { L.starsIn["бонус цвета ×2", default: 0] += got - o.stars }
            }
            return ok
        }
        if let obj = g.nextObject, g.state.stars >= obj.stars {
            let loc = g.state.locationIndex
            let ok = act("стройка", 6.0) { g.restore(object: obj.id) }
            if g.state.locationIndex != loc, locationDay[loc] == nil { locationDay[loc] = day }
            if g.valleyFinished, finishedDay == nil { finishedDay = day; locationDay[loc] = day }
            if ok { return true }
        }
        // the golden lap: gild the next object as soon as stars and coins allow
        if g.canGild, act("позолота", 6.0, { g.gild() }) { return true }
        // a second big order for gems: everyone who spends gems at all, except novices and savers
        if p.gemsForEnergy, p.skill != .novice, g.extraBigOrderAvailable, g.state.gems >= g.extraBigOrderPrice + 60 {
            if act("второй большой заказ", 4.0, { g.buyExtraBigOrder() }) { return true }
        }
        let v = scan()
        var reserved = Set<Int>()
        var need: [String: Int] = [:]
        var needTiers: [String: [Int]] = [:]
        for o in g.state.orders {
            for c in g.matchingCells(for: o) { reserved.insert(c) }
            for m in g.missing(for: o) {
                need[m.key, default: 0] += 1
                needTiers[m.chain, default: []].append(m.tier)
            }
        }
        for vis in v.visitors where v.kinds[vis.wants.key] == nil {
            need[vis.wants.key, default: 0] += 1
            needTiers[vis.wants.chain, default: []].append(vis.wants.tier)
        }
        let skilled = p.skill.rawValue >= BotSkill.strong.rawValue

        // the rush: generators are free for a few seconds, everybody taps as fast as they can
        if g.isFrenzy, v.empty > 1, !v.gens.isEmpty {
            let gens = v.gens.sorted { ($0.gen.tier, $0.cell) > ($1.gen.tier, $1.cell) }
            let choice = gens.first { needTiers[$0.gen.chain] != nil } ?? gens[0]
            if act("генераторы", moveCost * 0.3, { g.tap(at: choice.cell) }) { return true }
        }

        // generators of the same tier merge into a stronger one
        for i in v.gens.indices {
            for j in v.gens.indices where j > i && v.gens[i].gen == v.gens[j].gen
                && v.gens[i].gen.tier + 1 < (g.catalog.chain(v.gens[i].gen.chain)?.generatorTiers ?? 5) {
                return act("поле", moveCost) { g.move(from: v.gens[i].cell, to: v.gens[j].cell) }
            }
        }
        // chests: skilled players merge pairs first and keep energy chests for an empty bar
        if skilled {
            for i in v.chests.indices {
                for j in v.chests.indices where j > i && v.chests[i].kind == v.chests[j].kind
                    && v.chests[i].tier == v.chests[j].tier && v.chests[i].tier < 2 {
                    return act("поле", moveCost) { g.move(from: v.chests[i].cell, to: v.chests[j].cell) }
                }
            }
            for (t, cells) in v.gifts.sorted(by: { $0.key < $1.key }) where t < 3 && cells.count >= 2 {
                return act("поле", moveCost) { g.move(from: cells[0], to: cells[1]) }
            }
        }
        for c in v.chests {
            if c.kind == .energy, skilled, g.state.energy >= 5, v.empty > 1 { continue }
            return act("сундуки", 1.5) { g.tap(at: c.cell) }
        }
        for (t, cells) in v.gifts.sorted(by: { $0.key < $1.key }) where v.empty + 1 >= t + 2 {
            if let cell = cells.first { return act("подарки", 1.5) { g.tap(at: cell) } }
        }
        // a matching item frees the locked one
        if p.skill != .novice {
            for ice in v.ice where ice.item.tier < (g.catalog.chain(ice.item.chain)?.maxTier ?? 9) {
                if let from = v.kinds[ice.item.key]?.first(where: { !reserved.contains($0) }) {
                    return act("поле", moveCost) { g.move(from: from, to: ice.cell) }
                }
            }
        }
        for vis in v.visitors {
            if let from = v.kinds[vis.wants.key]?.first(where: { !reserved.contains($0) }) ?? v.kinds[vis.wants.key]?.first {
                return act("гости", moveCost) { g.move(from: from, to: vis.cell) }
            }
        }
        if let r = v.rainbows.first {
            // best: lift an item straight into what an order waits for
            var target: Int?
            var bestTier = -1
            for (cell, item) in v.itemAt where !reserved.contains(cell) && item.tier < 9 {
                let useful = (need[Item(item.chain, item.tier + 1).key] ?? 0) > 0
                let score = item.tier + (useful ? 100 : 0)
                if score > bestTier || (score == bestTier && cell < (target ?? Int.max)) { bestTier = score; target = cell }
            }
            if let target, bestTier >= 100 || !skilled || v.empty <= 2 {
                return act("поле", moveCost) { g.move(from: r, to: target) }
            }
        }
        // merges
        var pairs: [(from: Int, to: Int, useful: Bool, fog: Int)] = []
        for key in v.kinds.keys.sorted() {
            guard let cells = v.kinds[key] else { continue }
            let free = cells.filter { !reserved.contains($0) }
            guard free.count >= 2, let item = v.itemAt[free[0]], item.tier < (g.catalog.chain(item.chain)?.maxTier ?? 9) else { continue }
            let useful = (needTiers[item.chain] ?? []).contains { $0 > item.tier }
            var to = free[1], from = free[0], fog = 0
            if skilled {
                for c in free {
                    let n = fogNeighbors(c, v)
                    if n > fog { fog = n; to = c }
                }
                from = free.first { $0 != to } ?? free[0]
            }
            pairs.append((from, to, useful, fog))
        }
        if !pairs.isEmpty {
            let pick: (from: Int, to: Int, useful: Bool, fog: Int)
            if roll() < mistake {
                pick = pairs[Int(roll() * Double(pairs.count)) % pairs.count]
            } else {
                pick = pairs.max { a, b in
                    (a.useful ? 10 : 0) + a.fog < (b.useful ? 10 : 0) + b.fog
                } ?? pairs[0]
            }
            return act("поле", moveCost) { g.move(from: pick.from, to: pick.to) }
        }
        // rewards that did not fit come back from the storage
        if let i = g.state.storage.indices.first(where: { g.state.storage[$0].item == nil }), v.empty >= 3 {
            return act("поле", moveCost) { g.retrieve(storageIndex: i) != nil }
        }
        if !g.state.storage.isEmpty, v.empty >= 8 {
            return act("поле", moveCost) { g.retrieve(storageIndex: 0) != nil }
        }
        // generator tap
        guard !v.gens.isEmpty else { lastBlock = "jam"; return false }
        if v.empty == 0 {
            if makeSpace(v, reserved, needTiers) { return true }
            lastBlock = "jam"
            return false
        }
        let boost = chooseBoost()
        var guardN = 0
        while g.state.spawnBoost != boost, guardN < 5 { g.cycleBoost(); guardN += 1 }
        if !g.isFrenzy, g.state.energy < g.state.spawnBoost {
            if g.state.spawnBoost > 1 { g.fitBoost() }
            if g.state.energy < g.state.spawnBoost { lastBlock = "wall"; return false }
        }
        var demand: [String: Int] = [:]
        for (chain, tiers) in needTiers { demand[chain] = tiers.reduce(0) { $0 + (1 << $1) } }
        for (cell, item) in v.itemAt where !reserved.contains(cell) {
            if let top = needTiers[item.chain]?.max(), item.tier < top { demand[item.chain, default: 0] -= item.value }
        }
        let gens = v.gens.sorted { ($0.gen.tier, $0.cell) > ($1.gen.tier, $1.cell) }
        var choice = gens[0]
        if roll() < mistake {
            choice = gens[Int(roll() * Double(gens.count)) % gens.count]
        } else {
            var best = Int.min
            for x in gens {
                let d = demand[x.gen.chain] ?? -1000
                if d > best { best = d; choice = x }
            }
        }
        let ok = act("генераторы", moveCost * 0.5) { g.tap(at: choice.cell) }
        if !ok { lastBlock = g.state.energy < 1 ? "wall" : "jam" }
        return ok
    }

    private func chooseBoost() -> Int {
        let opts = g.boostOptions
        guard opts.count > 1 else { return 1 }
        switch p.skill {
        case .novice: return 1
        case .regular: return g.state.energy > 150 && opts.contains(2) ? 2 : 1
        case .strong, .expert:
            return opts.filter { g.state.energy >= 30 * $0 }.max() ?? 1
        }
    }

    /// The board is full: put a spare piece into the storage or sell the least useful one.
    private func makeSpace(_ v: BoardView, _ reserved: Set<Int>, _ needTiers: [String: [Int]]) -> Bool {
        let items = v.itemAt.filter { !reserved.contains($0.key) }
        func useful(_ i: Item) -> Bool { (needTiers[i.chain] ?? []).contains { $0 > i.tier } }
        if p.skill.rawValue >= BotSkill.strong.rawValue, g.state.storage.count < g.state.storageSize,
           let keep = items.filter({ !useful($0.value) }).max(by: { ($0.value.tier, $0.key) < ($1.value.tier, $1.key) }) {
            return act("поле", moveCost) { g.store(at: keep.key) }
        }
        let pool = items.isEmpty ? v.itemAt : items
        guard !pool.isEmpty else { return false }
        let sorted = pool.sorted { a, b in
            let ka = (useful(a.value) ? 1 : 0, a.value.tier, a.key), kb = (useful(b.value) ? 1 : 0, b.value.tier, b.key)
            return ka < kb
        }
        let pick = p.skill == .novice && roll() < 0.5 ? sorted[Int(roll() * Double(sorted.count)) % sorted.count] : sorted[0]
        L.jamSells += 1
        return act("продажа", moveCost) { g.sell(at: pick.key) > 0 }
    }

    // MARK: energy is out

    private func refill() -> Bool {
        guard lastBlock == "wall" else { return false }
        let before = g.state.energy
        // kept energy chests
        for k in g.state.cells.indices {
            if case .chest(.energy, _)? = g.state.cells[k] {
                act("сундуки", 1.5) { g.tap(at: k) }
                return true
            }
        }
        if p.skill != .novice, g.state.level >= MiniGames.albumLevel {
            for o in [2, 1, 0] where g.state.dupeStars >= Album.dupeEnergy[o].stars {
                if act("альбом", 5, { g.exchangeDupesForEnergy(o) }) { return true }
            }
        }
        if p.ads, g.adEnergyLeft > 0 {
            if act("реклама", 35, { g.claimAdEnergy() }) { return true }
        }
        let bought = g.state.coinEnergyDay == clock.t.utcDay ? g.state.coinEnergyBought : 0
        if bought < p.coinEnergy, let price = g.coinEnergyPrice, g.state.coins >= price {
            if act("энергия за монеты", 5, { g.buyEnergyForCoins() }) { return true }
        }
        if p.coinEnergy > 0, p.skill != .novice {
            for (i, slot) in g.market.enumerated() where !slot.sold && slot.currency == .coins {
                if case .chest(.energy, _) = slot.goods, g.state.coins >= slot.price + 300 {
                    if act("лавка", 6, { g.buyMarketSlot(i) }) { return true }
                }
            }
        }
        if offerPass() { if g.state.energy > before { return true } }
        if p.gemsForEnergy || p.spend != .none {
            for pack in [2, 1, 0] {
                let pk = Shop.energyForGems[pack]
                if p.spend == .none && pack > 0 { continue }
                if g.state.gems >= pk.gems {
                    if act("энергия за кристаллы", 5, { g.buyEnergy(pack: pack) }) { return true }
                }
            }
        }
        // straight from the shop
        switch p.spend {
        case .whale:
            if buy("gems_4") { return act("энергия за кристаллы", 5) { g.buyEnergy(pack: 2) } }
        case .dolphin:
            if roll() < 0.25, buy("gems_2") { return act("энергия за кристаллы", 5) { g.buyEnergy(pack: 1) } }
            if g.state.level >= Game.ladderLevel, roll() < 0.1, g.state.onePlusDay == nil || g.state.onePlusClaimed, buy("one_plus") { return true }
        case .minnow:
            if roll() < 0.03, buy("gems_1") { return act("энергия за кристаллы", 5) { g.buyEnergy(pack: 0) } }
        case .none:
            break
        }
        return g.state.energy > before
    }

    @discardableResult
    private func buy(_ id: String) -> Bool {
        guard p.spend != .none, let price = Bot.prices[id] else { return false }
        let cap = (Bot.budget[p.spend] ?? 0) * Double(max(0, day - 1) / 30 + 1)
        guard L.dollars + price <= cap else { return false }
        txn += 1
        let ok = act("покупка", 20) { g.grantPurchase(id, transactionId: "sim-\(txn)") }
        if ok {
            L.dollars += price
            L.purchases[id, default: 0] += 1
        }
        return ok
    }

    /// The game shows its best offer; the bot takes it or not. true = bought.
    @discardableResult
    private func offerPass() -> Bool {
        let list = g.offers()
        for o in list {
            if firstOffer[o.reason.rawValue] == nil { firstOffer[o.reason.rawValue] = day }
        }
        guard let o = list.first(where: { $0.productId != nil }) else { return false }
        g.markOfferShown(o.reason)
        offersShown[o.reason.rawValue, default: 0] += 1
        guard let pid = o.productId, let chance = Bot.offerChance[p.spend]?[o.reason] else { return false }
        return roll() < chance && buy(pid)
    }

    // MARK: start of a visit

    private func dailies() {
        if g.calendarReady { act("календарь", 4) { g.claimCalendar() } }
        if g.canClaimQuestChest { act("задания дня", 4) { g.claimQuestChest() } }
        if g.onePlusFreeReady { act("покупка", 3) { g.claimOnePlusFree() } }
        // gift ladder: free steps are taken, paid ones by wallet
        if g.isLadderOpen {
            var n = 0
            while g.state.ladderStep < Game.ladderSteps, n < 10 {
                n += 1
                let k = g.state.ladderStep
                if let pid = Game.ladderPaid[k] {
                    let key = "\(g.state.ladderDay)-\(k)"
                    guard !ladderAsked.contains(key) else { break }
                    ladderAsked.insert(key)
                    let idx = k / 2
                    let chance = Bot.ladderChance[p.spend]?[min(2, idx)] ?? 0
                    if !(roll() < chance && buy(pid)) { break }
                } else if !act("тропинка подарков", 3, { g.claimLadderFree() }) {
                    break
                }
            }
        }
        if g.workshopsOpen {
            act("мастерские", 3) { g.collectAllWorkshops(); return true }
            for i in 0..<Workshops.deliverySlots where g.canShip(i) {
                act("мастерские", 3) { g.ship(i) }
            }
        }
        if g.state.level >= MiniGames.albumLevel {
            var n = 0
            for kind in PackKind.allCases {
                while (g.state.packs[kind.rawValue] ?? 0) > 0, n < 40 {
                    n += 1
                    act("альбом", 4) { !g.openPack(kind).isEmpty }
                }
            }
            while g.treasurePacks > 0, n < 60 { n += 1; act("альбом", 4) { !g.openTreasurePack().isEmpty } }
            if p.skill != .novice, g.state.dupeStars >= (Album.dupeShop[.gold] ?? 120) {
                act("альбом", 4) { g.buyPackWithDupes(.gold) }
            }
        }
        for chain in g.catalog.chains where g.isChainComplete(chain.id) && !g.state.chainRewardsClaimed.contains(chain.id) {
            act("альбом цепочек", 4) { g.claimChainReward(chain.id) }
        }
        for i in Wardrobe.steps.indices where g.wardrobeGiftReady(i) {
            act("гардероб", 4) { g.claimWardrobeGift(i) }
        }
        if g.state.level >= MiniGames.minLevel {
            var n = 0
            while g.state.brushes >= 1, n < 60 {
                n += 1
                let ok: Bool
                switch g.currentMiniGame {
                case .trail: ok = act("мини-игры", 4) { g.rollDice(bet: 1) }
                case .wheel: ok = act("мини-игры", 4) { g.spinWheel(bet: 1) != nil }
                case .drip: ok = act("мини-игры", 4) { g.dropPaint(bet: 1) != nil }
                }
                if !ok { break }
            }
        }
        coinSinks()
        offerPass()
    }

    /// Where coins go: stronger generators, workshops, tickets, the fountain, outfits.
    private func coinSinks() {
        var n = 0
        while n < 12 {
            n += 1
            // the golden lap comes first once its stars are there: other sinks get what is left
            let gold = g.nextGolden
            let reserve = gold.map { g.state.stars >= $0.stars / 2 ? $0.coins : 0 } ?? 0
            let coins = g.state.coins - reserve
            // an upgrade that pays back (generator, workshop) and costs no more than the gild itself is
            // bought before it; HUE_SIM_BAL=botGoldFirst=1 turns this off (gilding before everything)
            func purse(_ price: Int) -> Int {
                !BotSimTests.goldFirst && price <= (gold?.coins ?? 0) ? g.state.coins : coins
            }
            // cheapest generator upgrade
            var gen: (String, Int)?
            for chain in g.state.unlockedChains.sorted() {
                if let price = g.genUpgradePrice(chain), price < (gen?.1 ?? Int.max) { gen = (chain, price) }
            }
            var shop: (String, Int)?
            if g.workshopsOpen {
                for w in Workshops.order where g.workshopAvailable(w) {
                    if let price = g.workshopPrice(w), price < (shop?.1 ?? Int.max) { shop = (w, price) }
                }
            }
            if let shop, shop.1 <= (gen?.1 ?? Int.max), purse(shop.1) >= shop.1 {
                if act("мастерские", 5, { g.upgradeWorkshop(shop.0) }) { continue }
            }
            if let gen, purse(gen.1) >= gen.1 + 200 {
                if act("улучшение генераторов", 5, { g.upgradeGenerator(gen.0) }) { continue }
            }
            if let slot = g.storageSlotCost, slot.currency == .coins, p.skill != .novice, coins >= slot.price * 2 {
                if act("склад", 4, { g.buyStorageSlot() }) { continue }
            }
            if g.lotteryOpen, g.lotteryLeft > 0 {
                let price = g.lotteryPrice
                let limit = p.skill == .expert ? 1500 : 450
                if price <= limit, coins >= price + 800 {
                    if act("банка удачи", 6, { g.drawLottery() != nil }) { continue }
                }
            }
            if g.fountainOpen, g.fountainNext != nil, coins >= 4000 {
                let had = g.state.coins
                if act("фонтан", 5, { !g.throwCoins(coins >= 8000 ? 2000 : 500).isEmpty || g.state.coins < had }) { continue }
            }
            if g.wardrobeOpen, coins >= 9000 {
                var done = false
                for w in Workshops.order where g.workshopAvailable(w) && !done {
                    for k in 0..<Wardrobe.prices.count where !g.ownsOutfit(w, k) && coins >= Wardrobe.prices[k] + 2000 {
                        if act("гардероб", 6, { g.buyOutfit(w, k) }) { done = true; break }
                    }
                }
                if done { continue }
            }
            break
        }
        // an item an order waits for, straight from Plum's shop
        if p.skill.rawValue >= BotSkill.strong.rawValue {
            var wanted = Set<String>()
            for o in g.state.orders { for m in g.missing(for: o) { wanted.insert(m.key) } }
            for (i, slot) in g.market.enumerated() where !slot.sold && slot.currency == .coins {
                let spare = g.state.coins - (g.nextGolden?.coins ?? 0)
                if case .item(let it) = slot.goods, wanted.contains(it.key), spare >= slot.price + 500, g.emptyCount > 1 {
                    act("лавка", 5) { g.buyMarketSlot(i) }
                }
            }
        }
    }

    // MARK: a visit and a day

    func session(at start: Date) {
        if clock.t < start { clock.t = start }
        regen(full: true)
        L.sessions += 1
        let began = clock.t
        let limit = began.addingTimeInterval(p.minutes * 60)
        dailies()
        var end = "time"
        var n = 0
        while clock.t < limit {
            n += 1
            if n > 30000 { end = "guard"; break }
            lastBlock = ""
            if step() { continue }
            if refill() { continue }
            end = lastBlock.isEmpty ? "jam" : lastBlock
            break
        }
        if g.canClaimQuestChest { act("задания дня", 4) { g.claimQuestChest() } }
        let mins = clock.t.timeIntervalSince(began) / 60
        L.minutes += mins
        switch end {
        case "wall":
            L.walls += 1
            L.wallMinutes += mins
            if mins < 2 { L.shortSessions += 1 }
        case "time": L.timeouts += 1
        default: L.jams += 1
        }
    }

    func playDay(_ d: Int, dayStart: Date) {
        day = d
        ordersAtDayStart = g.state.ordersTotal
        for i in 0..<p.sessions {
            let hour = p.sessions == 1 ? 19.0 : 8.0 + 14.0 * Double(i) / Double(p.sessions - 1)
            session(at: dayStart.addingTimeInterval(hour * 3600))
        }
        if g.state.ordersTotal == ordersAtDayStart { L.zeroOrderDays += 1 }
    }

    func snap() -> BotSnap {
        var s = BotSnap()
        s.level = g.state.level
        s.location = g.state.locationIndex
        s.objects = g.state.restored.count
        s.gilded = g.state.gilded.count
        s.orders = g.state.ordersTotal
        s.openCells = g.state.cells.filter { if case .fog? = $0 { return false }; return true }.count
        s.coins = g.state.coins
        s.gems = g.state.gems
        s.winterSteps = g.state.winterPaid
        s.winterLights = g.state.winterLights
        s.ledger = L
        return s
    }
}

final class BotSimTests: XCTestCase {
    static let checkpoints = [1, 2, 3, 5, 7, 10, 14, 21, 30, 45, 60]
    /// Bot option: gilding before every other coin sink (HUE_SIM_BAL=botGoldFirst=1).
    static var goldFirst = false

    func testBotSim() throws {
        let env = ProcessInfo.processInfo.environment
        guard env["HUE_SIM"] != nil else { return }
        let days = Int(env["HUE_SIM_DAYS"] ?? "") ?? 30
        let seeds = Int(env["HUE_SIM_SEEDS"] ?? "") ?? 3
        let wasLive = Game.miniGamesLive
        Game.miniGamesLive = true
        defer { Game.miniGamesLive = wasLive }
        // Feb 1, 2027, 00:00 UTC: outside the winter event
        // HUE_SIM_START (unix seconds) moves the start, e.g. 1798243200 = Dec 26, 2026 to play the winter event
        let start = Date(timeIntervalSince1970: Double(env["HUE_SIM_START"] ?? "") ?? 1_801_440_000)
        let marks = BotSimTests.checkpoints.filter { $0 <= days }
        // What-if runs without touching the rules:
        // HUE_SIM_STARS=1,1,1.5,2,2,2,2,2 multiplies the star prices of locations 1...8,
        // HUE_SIM_BAL=xpBase=12;comboPerMerge=0.05 overrides numbers of Balance.
        let variant = env["HUE_SIM_NAME"] ?? ""
        let starScale = (env["HUE_SIM_STARS"] ?? "").split(separator: ",").compactMap { Double($0) }
        var catalog = Catalog.standard
        if !starScale.isEmpty {
            let locations = catalog.locations.enumerated().map { i, loc in
                let k = i < starScale.count ? starScale[i] : (starScale.last ?? 1)
                return LocationDef(id: loc.id, chains: loc.chains, villagers: loc.villagers,
                                   objects: loc.objects.map { ObjectDef(id: $0.id, stars: max(1, Int((Double($0.stars) * k).rounded()))) })
            }
            catalog = Catalog(chains: catalog.chains, locations: locations, visitors: catalog.visitors)
        }
        var balance = Balance()
        for pair in (env["HUE_SIM_BAL"] ?? "").split(separator: ";") {
            let kv = pair.split(separator: "=")
            guard kv.count == 2, let x = Double(kv[1]) else { continue }
            switch String(kv[0]) {
            case "xpBase": balance.xpBase = Int(x)
            case "restoreXpPerStar": balance.restoreXpPerStar = Int(x)
            case "comboPerMerge": balance.comboPerMerge = x
            case "comboChainBonus": balance.comboChainBonus = x
            case "frenzyFatigue": balance.frenzyFatigue = x
            case "frenzyDuration": balance.frenzyDuration = x
            case "luckyChance": balance.luckyChance = x
            case "luckyMaxTier": balance.luckyMaxTier = Int(x)
            case "orderBrushChance": balance.orderBrushChance = x
            case "energyMax": balance.energyMax = Int(x)
            case "energyRegen": balance.energyRegen = x
            case "graceRegen": balance.graceRegen = x
            case "levelUpEnergy": balance.levelUpEnergy = Int(x)
            case "giftDropChance": balance.giftDropChance = x
            case "generatorUpgradeChance": balance.generatorUpgradeChance = x
            case "finishedStarCoins": balance.finishedStarCoins = Int(x)
            case "extraBigOrderGems": balance.extraBigOrderGems = Int(x)
            case "extraBigOrderLevel": balance.extraBigOrderLevel = Int(x)
            case "goldenStarsBase": balance.goldenStarsBase = Int(x)
            case "goldenStarsStep": balance.goldenStarsStep = Int(x)
            case "goldenCoinsPerStar": balance.goldenCoinsPerStar = Int(x)
            case "botGoldFirst": BotSimTests.goldFirst = x != 0
            default: XCTFail("unknown balance key \(kv[0])")
            }
        }
        let starTotals = catalog.locations.map { String($0.objects.reduce(0) { $0 + $1.stars }) }.joined(separator: ", ")
        var out = "# Huemend: боты, \(days) дней, по \(seeds) прогона на тип" + (variant.isEmpty ? "" : ", вариант «\(variant)»") + "\n\n"
        out += "Звёзд на локацию: " + starTotals + ". Правки баланса: " + (env["HUE_SIM_BAL"] ?? "нет") + "\n\n"
        var rows: [(BotProfile, [Int: [BotSnap]], [Bot])] = []
        var timing: [String] = []
        // HUE_SIM_PROFILES=3,4,5 plays only those types (numbers from 0, as in BotProfile.all)
        let only = Set((env["HUE_SIM_PROFILES"] ?? "").split(separator: ",").compactMap { Int($0) })
        for (index, p) in BotProfile.all.enumerated() where only.isEmpty || only.contains(index) {
            let began = Date()
            var snaps: [Int: [BotSnap]] = [:]
            var bots: [Bot] = []
            for s in 0..<seeds {
                let bot = Bot(p, seed: UInt64(1000 + s * 77), start: start, catalog: catalog, balance: balance)
                for d in 0..<days {
                    bot.playDay(d + 1, dayStart: start.addingTimeInterval(Double(d) * 86400))
                    if marks.contains(d + 1) { snaps[d + 1, default: []].append(bot.snap()) }
                }
                bots.append(bot)
            }
            rows.append((p, snaps, bots))
            timing.append(p.name + ": " + String(format: "%.1f", Date().timeIntervalSince(began)) + " с")
        }
        func avg(_ xs: [Double]) -> Double { xs.isEmpty ? 0 : xs.reduce(0, +) / Double(xs.count) }
        func f0(_ x: Double) -> String { String(Int(x.rounded())) }
        func f1(_ x: Double) -> String { String(format: "%.1f", x) }
        func sum(_ d: [String: Int]) -> Int { d.values.reduce(0, +) }
        func row(_ cells: [String]) -> String { "| " + cells.joined(separator: " | ") + " |\n" }
        func table(_ title: String, _ cols: [String]) -> String {
            let line = cols.map { _ in "---" }.joined(separator: "|")
            return "\n## " + title + "\n\n" + row(cols) + "|" + line + "|\n"
        }
        func dayOf(_ ds: [Int], _ n: Int) -> String {
            if ds.isEmpty { return "-" }
            let d = "д" + f1(avg(ds.map { Double($0) }))
            return ds.count < n ? d + " (\(ds.count)/\(n))" : d
        }
        let last = marks.last ?? days
        let dayCols = marks.map { "д\($0)" }

        func byDay(_ title: String, digits: Int, _ pick: (BotSnap) -> Double) -> String {
            var t = table(title, ["Тип игрока"] + dayCols)
            for (p, snaps, _) in rows {
                var cells = [p.name]
                for m in marks {
                    let x = avg((snaps[m] ?? []).map(pick))
                    cells.append(digits == 0 ? f0(x) : f1(x))
                }
                t += row(cells)
            }
            return t
        }
        out += byDay("Уровень по дням", digits: 1) { Double($0.level) }
        out += byDay("Починено объектов долины (всего 64, по 8 на локацию)", digits: 1) { Double($0.objects) }
        out += byDay("Позолочено объектов («Золотая долина», всего 64; открывается после восьмой локации)", digits: 1) { Double($0.gilded) }
        out += byDay("Открытых клеток поля (из 63)", digits: 0) { Double($0.openCells) }
        out += byDay("Заказов сдано", digits: 0) { Double($0.orders) }

        out += table("Сессии за \(last) дней", ["Тип игрока", "минут в день", "минут за заход", "упёрся в энергию", "из них раньше 2 мин", "хватило времени", "поле забито", "минута стены", "энергии в день", "дней без заказов", "продаж от тесноты"])
        for (p, snaps, _) in rows {
            let ls = (snaps[last] ?? []).map(\.ledger)
            let ses = avg(ls.map { Double($0.sessions) })
            func pct(_ x: Double) -> String { ses > 0 ? f0(100 * x / ses) + "%" : "-" }
            let walls = avg(ls.map { Double($0.walls) })
            let minutes = avg(ls.map { $0.minutes })
            let wallMin = avg(ls.map { $0.wallMinutes })
            var cells = [p.name]
            cells.append(f1(minutes / Double(last)))
            cells.append(f1(minutes / max(1, ses)))
            cells.append(pct(walls))
            cells.append(pct(avg(ls.map { Double($0.shortSessions) })))
            cells.append(pct(avg(ls.map { Double($0.timeouts) })))
            cells.append(pct(avg(ls.map { Double($0.jams) })))
            cells.append(walls > 0 ? f1(wallMin / walls) : "-")
            cells.append(f0(avg(ls.map { Double($0.energySpent) }) / Double(last)))
            cells.append(f1(avg(ls.map { Double($0.zeroOrderDays) })))
            cells.append(f0(avg(ls.map { Double($0.jamSells) })))
            out += row(cells)
        }

        /// Average per day from the start to day `upTo`, by source.
        func breakdown(_ title: String, upTo: Int, _ pick: (BotLedger) -> [String: Int]) -> String {
            var keys: [String: Int] = [:]
            for (_, snaps, _) in rows {
                for s in snaps[upTo] ?? [] {
                    for (k, v) in pick(s.ledger) { keys[k, default: 0] += v }
                }
            }
            let cols = keys.sorted { a, b in a.value != b.value ? a.value > b.value : a.key < b.key }.map { $0.key }
            var t = table(title + ", в среднем в день за первые \(upTo) дн.", ["Тип игрока", "всего"] + cols)
            let div = Double(upTo)
            for (p, snaps, _) in rows {
                let ls = (snaps[upTo] ?? []).map { pick($0.ledger) }
                var cells = [p.name, f0(avg(ls.map { Double(sum($0)) }) / div)]
                for k in cols { cells.append(f0(avg(ls.map { Double($0[k] ?? 0) }) / div)) }
                t += row(cells)
            }
            return t
        }
        let windows = [1, 3, 7, last].filter { marks.contains($0) }
        out += byDay("Потрачено энергии всего к дню", digits: 0) { Double($0.ledger.energySpent) }
        out += byDay("Минут в игре всего к дню", digits: 0) { $0.ledger.minutes }
        for w in windows { out += breakdown("Энергия: откуда приходит", upTo: w) { $0.energyIn } }
        for w in windows { out += breakdown("Монеты: доход", upTo: w) { $0.coinsIn } }
        for w in windows { out += breakdown("Монеты: траты", upTo: w) { $0.coinsOut } }
        for w in windows { out += breakdown("Кристаллы: доход", upTo: w) { $0.gemsIn } }
        for w in windows { out += breakdown("Кристаллы: траты", upTo: w) { $0.gemsOut } }
        for w in windows { out += breakdown("Откуда берутся предметы (1 = один предмет первой ступени = один тап)", upTo: w) { $0.valueIn } }
        out += breakdown("Куда уходят предметы", upTo: last) { $0.valueOut }
        for w in windows { out += breakdown("Сундуки энергии: откуда приходят (в энергии)", upTo: w) { $0.chestIn } }
        for w in windows { out += breakdown("Звёзды: за что", upTo: w) { $0.starsIn } }
        out += breakdown("Тапы по генераторам", upTo: last) { $0.taps }
        out += table("Раж и запас энергии за \(last) дней", ["Тип игрока", "ражей в день", "ражей на 10 минут игры", "самый большой запас энергии"])
        for (p, snaps, _) in rows {
            let ls = (snaps[last] ?? []).map(\.ledger)
            let fr = avg(ls.map { Double($0.frenzies) })
            let mins = avg(ls.map { $0.minutes })
            out += row([p.name, f1(fr / Double(last)), f1(mins > 0 ? fr * 10 / mins : 0), f0(avg(ls.map { Double($0.energyPeak) }))])
        }
        out += table("Гонка красок за \(last) дней (12 ступеней; сундуки: 3 медный, 6 серебряный, 9 золотой, 12 алмазный)", ["Тип игрока", "гонок закончено", "ступеней в среднем", "медный, %", "серебряный, %", "золотой, %", "алмазный, %"])
        for (p, snaps, _) in rows {
            let all = (snaps[last] ?? []).flatMap { $0.ledger.raceSteps }
            let n = Double(max(1, all.count))
            func share(_ step: Int) -> String { f0(Double(all.filter { $0 >= step }.count) * 100 / n) }
            out += row([p.name, f1(Double(all.count) / Double(max(1, (snaps[last] ?? []).count))), f1(Double(all.reduce(0, +)) / n), share(3), share(6), share(9), share(12)])
        }
        out += byDay("Зимние огни: ступеней пройдено (из \(Winter.steps.count))", digits: 1) { Double($0.winterSteps) }
        out += byDay("Зимние огни: огоньков набрано", digits: 0) { Double($0.winterLights) }
        out += byDay("Монеты на руках", digits: 0) { Double($0.coins) }
        out += byDay("Кристаллы на руках", digits: 0) { Double($0.gems) }

        out += table("Деньги, $ нарастающим итогом", ["Тип игрока"] + dayCols + ["что купил (в среднем за прогон)"])
        for (p, snaps, bots) in rows where p.spend != .none {
            var bought: [String: Int] = [:]
            for b in bots { for (k, v) in b.L.purchases { bought[k, default: 0] += v } }
            let sorted = bought.sorted { a, b in a.value != b.value ? a.value > b.value : a.key < b.key }
            let list = sorted.map { $0.key + " ×" + f1(Double($0.value) / Double(bots.count)) }.joined(separator: ", ")
            var cells = [p.name]
            for m in marks { cells.append(f1(avg((snaps[m] ?? []).map { $0.ledger.dollars }))) }
            cells.append(list)
            out += row(cells)
        }

        let reasons = ["starter", "rescue", "chapterAlmost", "levelAlmost", "piggyFull", "raceAlmost", "albumOneAway", "albumFinal"]
        out += table("Когда игра впервые даёт повод заплатить (день; «-» = ни разу) и сколько раз показала", ["Тип игрока"] + reasons)
        for (p, _, bots) in rows {
            var cells = [p.name]
            for r in reasons {
                let ds = bots.compactMap { $0.firstOffer[r] }
                let shown = avg(bots.map { Double($0.offersShown[r] ?? 0) })
                cells.append(ds.isEmpty ? "-" : dayOf(ds, bots.count) + ", ×" + f1(shown))
            }
            out += row(cells)
        }

        let levels = [2, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 16, 22]
        out += table("На какой день взят уровень (2 календарь, 5 мини-игры, 6 тропинка и ряд поля, 7 гонка, 8 альбом и ×2, 9 марафон, 10 банка и ряд поля, 11 фонтан, 12 мастерские, 13 студия, 14 гардероб и ряд поля, 16 ×4, 22 ×8)", ["Тип игрока"] + levels.map { "ур. \($0)" })
        for (p, _, bots) in rows {
            var cells = [p.name]
            for l in levels { cells.append(dayOf(bots.compactMap { $0.levelDay[l] }, bots.count)) }
            out += row(cells)
        }
        out += table("На какой день закончена локация", ["Тип игрока"] + (1...8).map { "лок. \($0)" })
        for (p, _, bots) in rows {
            var cells = [p.name]
            for l in 0..<8 { cells.append(dayOf(bots.compactMap { $0.locationDay[l] }, bots.count)) }
            out += row(cells)
        }

        out += "\nВремя счёта: " + timing.joined(separator: "; ") + "\n"
        print("===SIM-REPORT-BEGIN===")
        print(out)
        print("===SIM-REPORT-END===")
        try? out.write(toFile: variant.isEmpty ? "sim-report.md" : "sim-report-\(variant).md", atomically: true, encoding: .utf8)
        XCTAssertFalse(rows.isEmpty)
    }
}
