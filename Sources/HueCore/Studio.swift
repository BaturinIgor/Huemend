import Foundation

/// «Мастерская красок» (coin sink, Igor Dec 21): paint-by-colour on Igor's paintings. Each
/// painting is split into areas (precomputed from its line art), every area needs one fill of
/// one of six paints; paint jars are bought for coins. A finished painting pays gems and hangs in
/// the gallery, where frames are bought for coins (cosmetic).
public enum Studio {
    public static let minLevel = 10
    public static let paintings = 6
    public static let colors = 6
    public static let jarCoins = 60
    public static let jarFills = 5
    public static let doneGems = 20
    /// Wood (free), gold, crystal.
    public static let frameCoins = [0, 3000, 8000]
}

/// «Банка удачи»: honest odds shown on the screen, a few tickets a day, no flashing (child-safe).
public enum Lottery {
    public static let minLevel = 7
    public static let ticketCoins = 300
    public static let dailyTickets = 5
    /// Twelve prizes, rarest last (the gold pack is the jackpot). Weights sum to 100 = percent.
    public static let prizes: [(weight: Int, reward: OrderReward)] = [
        (20, .energy(20)), (14, .gems(5)), (10, .energy(50)), (12, .pack(.copper)), (10, .chest(.energy, 0)), (7, .rainbow),
        (7, .gems(15)), (6, .chest(.coins, 1)), (5, .chest(.gems, 1)), (4, .pack(.silver)), (2, .gems(50)), (3, .pack(.gold)),
    ]
    public static var jackpot: OrderReward { prizes[prizes.count - 1].reward }
    /// Luck meter: every draw without the jackpot adds one; the 10th is the jackpot for sure.
    public static let luckMax = 10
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

    /// One ticket: returns the prize (already paid) or nil if no coins / no tickets left today.
    func drawLottery() -> OrderReward? {
        events = []
        guard lotteryOpen, lotteryLeft > 0, pay(Lottery.ticketCoins, .coins) else { return nil }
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
