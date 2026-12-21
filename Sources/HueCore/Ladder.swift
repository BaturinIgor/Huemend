import Foundation

/// Donation formats from the market analysis (Igor, Dec 20):
/// - «Тропинка подарков»: a sandwich ladder. Free and paid steps alternate and must be taken in order,
///   so a paid step always opens free gifts after it. A new ladder every 3 days from level 5.
/// - «1+1»: buy a pack today, the same pack is free tomorrow.
/// - Growing reward: every paid purchase within 24 h gives a bigger bonus on gems (+10/25/50%).
public extension Game {
    static let ladderLevel = 5
    static let ladderPeriodDays = 3
    /// Product id per step, nil = free step.
    static let ladderPaid: [Int: String] = [1: "ladder_1", 3: "ladder_2", 5: "ladder_3"]
    static let ladderSteps = 8

    static func ladderRewards(step: Int) -> [OrderReward] {
        switch step {
        case 0: return [.energy(20)]
        case 1: return [.gems(60), .energy(150)]
        case 2: return [.chest(.energy, 1)]
        case 3: return [.gems(150), .energy(300), .gift(2)]
        case 4: return [.chest(.gems, 1), .rainbow]
        case 5: return [.gems(400), .energy(600), .pack(.gold)]
        case 6: return [.chest(.gems, 2), .gift(3)]
        default: return [.chest(.gems, 2), .pack(.diamond), .rainbow, .treasurePack]
        }
    }

    var isLadderOpen: Bool { state.level >= Game.ladderLevel }

    /// Starts a fresh ladder when the 3-day period changes.
    internal func refreshLadder() {
        guard isLadderOpen else { return }
        let period = now().utcDay / Game.ladderPeriodDays
        guard period > state.ladderDay else { return }
        state.ladderDay = period
        state.ladderStep = 0
    }

    /// Seconds until the current ladder resets.
    var ladderSecondsLeft: TimeInterval {
        guard state.ladderDay != Int.min else { return 0 }
        let next = Double((state.ladderDay + 1) * Game.ladderPeriodDays) * 86400
        return max(0, next - now().timeIntervalSince1970)
    }

    /// Takes the current step when it is free. Paid steps go through grantPurchase.
    @discardableResult
    func claimLadderFree() -> Bool {
        events = []
        refreshLadder()
        let k = state.ladderStep
        guard isLadderOpen, k < Game.ladderSteps, Game.ladderPaid[k] == nil else { return false }
        for r in Game.ladderRewards(step: k) { pay(r, mult: 1) }
        state.ladderStep += 1
        return true
    }

    // MARK: - 1+1

    static let onePlusRewards: [OrderReward] = [.gems(120), .energy(250), .chest(.energy, 1)]

    /// The free copy waits: bought on an earlier day and not yet taken.
    var onePlusFreeReady: Bool {
        guard let d = state.onePlusDay, !state.onePlusClaimed else { return false }
        return now().utcDay > d
    }

    /// Bought today, the free copy comes tomorrow.
    var onePlusWaiting: Bool {
        guard let d = state.onePlusDay, !state.onePlusClaimed else { return false }
        return now().utcDay == d
    }

    @discardableResult
    func claimOnePlusFree() -> Bool {
        events = []
        guard onePlusFreeReady else { return false }
        for r in Game.onePlusRewards { pay(r, mult: 1) }
        state.onePlusClaimed = true
        return true
    }

    // MARK: - Growing reward

    static let buyChainBonus = [0, 10, 25]

    /// Bonus percent the NEXT paid purchase would get.
    var buyChainNextBonus: Int {
        guard let s = state.buyChainStart, now().timeIntervalSince(s) < 86400 else { return 0 }
        return Game.buyChainBonus[min(Game.buyChainBonus.count - 1, state.buyChainCount)]
    }

    /// Called on every paid purchase; returns the bonus percent applied to its gems.
    internal func bumpBuyChain() -> Int {
        let bonus = buyChainNextBonus
        if bonus == 0 { state.buyChainStart = now(); state.buyChainCount = 1 } else { state.buyChainCount += 1 }
        return bonus
    }

    /// Paid-side handling for ladder and 1+1 products; called from grantPurchase.
    /// Gems in a reward with the growing-reward bonus on top (it is advertised for every purchase).
    private func boosted(_ r: OrderReward, _ bonus: Int) -> OrderReward {
        if case .gems(let n) = r { return .gems(n + n * bonus / 100) }
        return r
    }

    internal func grantSpecial(_ productId: String, bonus: Int = 0) {
        if let step = Game.ladderPaid.first(where: { $0.value == productId })?.key {
            refreshLadder()
            for r in Game.ladderRewards(step: step) { pay(boosted(r, bonus), mult: 1) }
            if state.ladderStep == step { state.ladderStep += 1 }
        }
        if productId == Winter.passProduct { grantWinterPass() }
        if productId == "one_plus" {
            // a free copy still waiting is paid out first, a second purchase never wipes it (r6 QA)
            if onePlusFreeReady || onePlusWaiting { for r in Game.onePlusRewards { pay(r, mult: 1) } }
            for r in Game.onePlusRewards { pay(boosted(r, bonus), mult: 1) }
            state.onePlusDay = now().utcDay
            state.onePlusClaimed = false
        }
    }
}
