import Foundation

/// «Мастерская красок» (coin sink, Igor Dec 21): paint-by-colour on Igor's paintings. Each
/// painting is split into areas (precomputed from its line art), every area needs one fill of
/// one of six paints; paint jars are bought for coins. A finished painting pays gems and hangs in
/// the gallery, where frames are bought for coins (cosmetic).
public enum Studio {
    public static let minLevel = 13
    public static let paintings = 6
    public static let colors = 6
    public static let jarCoins = 150
    public static let jarFills = 4
    public static let doneGems = 30
    /// Wood (free), gold, crystal.
    public static let frameCoins = [0, 3000, 8000]
}

/// «Банка удачи»: honest odds shown on the screen, a few tickets a day, no flashing (child-safe).
public enum Lottery {
    public static let minLevel = 10
    /// Tickets get dearer through the day: 1st 300 … 5th 1500 (the jar was a cheap gem faucet).
    public static let ticketLadder = [300, 450, 700, 1000, 1500]
    public static func ticketCoins(used: Int) -> Int { ticketLadder[min(max(0, used), ticketLadder.count - 1)] }
    public static let dailyTickets = 5
    /// Twelve prizes, rarest last (the gold pack is the jackpot). Weights sum to 100 = percent.
    public static let prizes: [(weight: Int, reward: OrderReward)] = [
        (20, .energy(20)), (14, .gems(5)), (10, .energy(50)), (12, .pack(.copper)), (10, .chest(.energy, 0)), (7, .rainbow),
        (7, .gems(15)), (6, .chest(.coins, 1)), (5, .chest(.gems, 1)), (4, .pack(.silver)), (2, .gems(50)), (3, .pack(.gold)),
    ]
    public static var jackpot: OrderReward { prizes[prizes.count - 1].reward }
    /// Luck meter: every draw without the jackpot adds one; the 15th is the jackpot for sure.
    public static let luckMax = 15
    public static var totalWeight: Int { prizes.reduce(0) { $0 + $1.weight } }
}

public enum FillResult: Equatable { case filled, finished(gems: Int), noPaint, invalid }

public extension Game {
    var studioOpen: Bool { state.level >= Studio.minLevel }
    var studioAllDone: Bool { state.paintIndex >= Studio.paintings }

    func paintFills(_ c: Int) -> Int { state.paint.indices.contains(c) ? state.paint[c] : 0 }

    @discardableResult
    func buyPaint(_ c: Int) -> Bool {
        events = []
        guard studioOpen, (0..<Studio.colors).contains(c), pay(Studio.jarCoins, .coins) else { return false }
        while state.paint.count < Studio.colors { state.paint.append(0) }
        state.paint[c] += Studio.jarFills
        return true
    }

    /// Fills `region` (1-based id from the painting's map) of the current painting with paint `c`.
    /// `total` = number of areas in the painting (the app knows it from the map file).
    func fillRegion(_ region: Int, color c: Int, total: Int) -> FillResult {
        events = []
        guard studioOpen, !studioAllDone, region >= 1, region <= total, !state.paintFilled.contains(region) else { return .invalid }
        guard paintFills(c) > 0 else { return .noPaint }
        state.paint[c] -= 1
        state.paintFilled.append(region)
        guard state.paintFilled.count >= total else { return .filled }
        state.paintingsDone.append(state.paintIndex)
        state.frames[String(state.paintIndex)] = 0
        state.paintIndex += 1
        state.paintFilled = []
        state.gems += Studio.doneGems
        return .finished(gems: Studio.doneGems)
    }

    func frame(of painting: Int) -> Int { state.frames[String(painting)] ?? 0 }

    /// Upgrade a finished painting's frame (only to a better one).
    @discardableResult
    func buyFrame(_ painting: Int, _ k: Int) -> Bool {
        events = []
        guard state.paintingsDone.contains(painting), Studio.frameCoins.indices.contains(k), k > frame(of: painting),
              pay(Studio.frameCoins[k], .coins) else { return false }
        state.frames[String(painting)] = k
        return true
    }

    var lotteryOpen: Bool { state.level >= Lottery.minLevel }
    var lotteryLeft: Int {
        let day = Int(now().timeIntervalSince1970 / 86400)
        if day < state.lotteryDay { return 0 }   // clock turned back: no fresh tickets
        return state.lotteryDay == day ? max(0, Lottery.dailyTickets - state.lotteryToday) : Lottery.dailyTickets
    }

    /// Seconds until fresh tickets (the next UTC day), nil while tickets are left today.
    var lotteryNextIn: TimeInterval? {
        guard lotteryLeft == 0 else { return nil }
        let t = now().timeIntervalSince1970
        let day = max(Double(state.lotteryDay), floor(t / 86400))
        return max(0, (day + 1) * 86400 - t)
    }

    /// Price of the next ticket today (dearer with each draw).
    var lotteryPrice: Int {
        let day = Int(now().timeIntervalSince1970 / 86400)
        return Lottery.ticketCoins(used: state.lotteryDay == day ? state.lotteryToday : 0)
    }

    /// One ticket: returns the prize (already paid) or nil if no coins / no tickets left today.
    func drawLottery() -> OrderReward? {
        events = []
        guard lotteryOpen, lotteryLeft > 0, pay(lotteryPrice, .coins) else { return nil }
        let day = Int(now().timeIntervalSince1970 / 86400)
        // tickets come back only when the day moves forward (turning the clock back gives nothing)
        if day > state.lotteryDay { state.lotteryDay = day; state.lotteryToday = 0 }
        state.lotteryToday += 1
        var roll = Int(random() * Double(Lottery.totalWeight))
        var prize = Lottery.prizes[0].reward
        for p in Lottery.prizes {
            if roll < p.weight { prize = p.reward; break }
            roll -= p.weight
        }
        state.lotteryLuck += 1
        if state.lotteryLuck >= Lottery.luckMax { prize = Lottery.jackpot }
        if prize == Lottery.jackpot { state.lotteryLuck = 0 }
        pay(prize, mult: 1)
        return prize
    }
}
