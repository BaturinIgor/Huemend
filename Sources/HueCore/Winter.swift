import Foundation

/// «Зимние огни» (Igor Dec 21): New Year event, Dec 26 – Jan 12 (local dates).
/// A cocoa stove appears on the board; its cocoa chain (10 tiers, art ev_winter_*) merges like any
/// chain and every merge lights the garland: 2^(tier-1) lights for the result tier, ×2 with the
/// paid holiday pass. 10 steps of rewards; step 4 and 7 upgrade the stove, the last gives the
/// winter Plum skin + a treasure pack. When the event ends cocoa left on the board turns into coins.
/// Winnable by play, buyable with the pass (Igor's rule).
public enum Winter {
    public static let chain = "cocoa"
    public static let minLevel = 4
    /// Lights needed for each step (cumulative). A steady free player reaches the top in ~2 weeks.
    public static let steps = [40, 120, 250, 450, 750, 1150, 1700, 2400, 3000, 3500]
    public static let passProduct = "winter_pass"
    public static let passBonusLights = 300
    /// Every delivered order lights the garland too (big order ×3), so the event moves without neglecting orders.
    public static let orderLights = 8
    /// After the tenth step the garland keeps paying: a small bonus every this many lights (bots: a payer
    /// finished the track on day 3 of 18 and had nothing left to play for).
    public static let tailEvery = 1500
    public static func tailNeed(_ n: Int) -> Int { (steps.last ?? 0) + tailEvery * (n + 1) }
    /// A pass that can no longer pay off (bought twice, or after the event) is paid back in gems.
    public static let passRefundGems = 500
    /// The pass leaves the shelf this long before the event ends.
    public static let passLastCall: TimeInterval = 48 * 3600
    /// Screenshots / QA: pretend the event is on.
    public static var force = false

    /// Season id (year of Dec 26) if `date` is inside the event window, local calendar.
    public static func season(at date: Date, calendar: Calendar = .current) -> Int? {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        guard let y = c.year, let m = c.month, let d = c.day else { return nil }
        if m == 12 && d >= 26 { return y }
        if m == 1 && d <= 12 { return y - 1 }
        return force ? (m == 12 ? y : y - 1) : nil
    }

    /// End of the window the season belongs to (Jan 13 00:00 local).
    public static func end(of season: Int, calendar: Calendar = .current) -> Date? {
        calendar.date(from: DateComponents(year: season + 1, month: 1, day: 13))
    }

    public static func lights(forTier t: Int) -> Int { 1 << max(0, t - 1) }

    public static func rewards(step: Int) -> [OrderReward] {
        switch step {
        case 0: return [.chest(.energy, 0)]
        case 1: return [.gems(10)]
        case 2: return [.pack(.copper), .gift(1)]
        case 3: return [.rainbow]                       // + stove upgrade
        case 4: return [.gems(25), .chest(.energy, 1)]
        case 5: return [.pack(.silver)]
        case 6: return [.gift(2), .rainbow]              // + stove upgrade
        case 7: return [.gems(50), .pack(.gold)]
        case 8: return [.chest(.gems, 2), .chest(.energy, 2)]
        case 9: return [.gems(100), .treasurePack]       // + winter skin
        default: return [.chest(.energy, 1), .gems(10)]  // bonus steps after the top, every `tailEvery` lights
        }
    }
    public static let stoveUpgradeSteps: Set<Int> = [3, 6]
    public static let skin = "winter"
}

public extension Game {
    var winterSeason: Int? { state.level >= Winter.minLevel ? calendarNow.winter : nil }
    var isWinter: Bool { winterSeason != nil && state.winterSeason == winterSeason }
    var winterNext: Int? { state.winterPaid < Winter.steps.count ? state.winterPaid : nil }
    var winterEnds: Date? { state.winterSeason.flatMap { Winter.end(of: $0) } }
    /// The pass is offered only while it can still pay off: not owned, more than 48 h left, steps left to climb.
    var winterPassOnSale: Bool {
        guard isWinter, !state.winterPass, state.winterPaid < Winter.steps.count - 1, let end = winterEnds else { return false }
        return end.timeIntervalSince(now()) > Winter.passLastCall
    }

    /// Opens the event (stove on the board) or, after it, melts the leftovers into coins.
    internal func refreshWinter() {
        if let s = winterSeason {
            // forward only: turning the clock back never reopens an older season
            guard state.winterSeason != s, s >= (state.winterSeason ?? .min) else { return }
            state.winterSeason = s
            state.winterLights = 0
            state.winterPaid = 0
            state.winterTail = 0
            state.winterPass = false
            state.winterMelted = false
            // round 12 bots: on a full board the stove went to the basket and expert players never saw the
            // event; now it waits for the first free cell like every new generator
            state.pendingGenerators.append(Winter.chain)
            placePendingGenerators()
            events.append(.winterStarted)
        } else if state.winterSeason != nil, !state.winterMelted, calendarNow.winter == nil {
            meltWinter()
        }
    }

    /// Event over: cocoa items become coins, stoves go away (board and storage).
    internal func meltWinter() {
        state.winterMelted = true
        var coins = 0
        for i in state.cells.indices {
            switch state.cells[i] {
            case .item(let it)? where it.chain == Winter.chain: coins += it.value; state.cells[i] = nil
            case .generator(let g)? where g.chain == Winter.chain: state.cells[i] = nil
            default: break
            }
        }
        state.storage.removeAll { p in
            switch p {
            case .item(let it) where it.chain == Winter.chain: coins += it.value; return true
            case .generator(let g) where g.chain == Winter.chain: return true
            default: return false
            }
        }
        state.coins += coins
    }

    internal func winterMerged(tier: Int, count: Int = 1) {
        guard isWinter else { return }
        addWinterLights(Winter.lights(forTier: tier) * count * (state.winterPass ? 2 : 1))
    }

    internal func addWinterLights(_ n: Int) {
        state.winterLights += n
        while let k = winterNext, state.winterLights >= Winter.steps[k] {
            for r in Winter.rewards(step: k) { pay(r, mult: 1) }
            if Winter.stoveUpgradeSteps.contains(k) { upgradeStoves() }
            if k == Winter.steps.count - 1, !state.purchased.contains("skin_" + Winter.skin) {
                state.purchased.append("skin_" + Winter.skin)
                state.equippedSkin = Winter.skin
            }
            state.winterPaid += 1
            events.append(.winterStep(k))
        }
        while state.winterPaid >= Winter.steps.count, state.winterLights >= Winter.tailNeed(state.winterTail) {
            for r in Winter.rewards(step: Winter.steps.count + state.winterTail) { pay(r, mult: 1) }
            state.winterTail += 1
            events.append(.winterStep(Winter.steps.count + state.winterTail - 1))
        }
    }

    /// Every cocoa stove on the board / in storage goes up one tier (max 4).
    internal func upgradeStoves() {
        for i in state.cells.indices {
            if case .generator(let g)? = state.cells[i], g.chain == Winter.chain {
                state.cells[i] = .generator(Generator(g.chain, min(4, g.tier + 1)))
            }
        }
        state.storage = state.storage.map { p in
            if case .generator(let g) = p, g.chain == Winter.chain { return .generator(Generator(g.chain, min(4, g.tier + 1))) }
            return p
        }
    }

    /// The paid holiday pass: lights ×2 for the rest of the event + an instant head start.
    func grantWinterPass() {
        // bought a second time, or the purchase landed after the event: gems instead of nothing
        guard isWinter, !state.winterPass else { state.gems += Winter.passRefundGems; return }
        state.winterPass = true
        if isWinter { addWinterLights(Winter.passBonusLights) }
    }
}
