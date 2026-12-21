import Foundation

/// Energy marathon (Igor, Dec 20): once a day a 5-hour window; energy spent in it climbs 5 steps
/// with juicier rewards each. The top steps need more energy than a day of regen: the reason to
/// buy energy or use the ×4/×8 boost.
public extension Game {
    static func marathonRewards(step: Int) -> [OrderReward] {
        switch step {
        case 0: return [.chest(.energy, 0)]
        case 1: return [.gems(5), .pack(.copper)]
        case 2: return [.chest(.energy, 0), .rainbow]
        case 3: return [.gems(15), .pack(.silver)]
        default: return [.chest(.gems, 1), .gift(2), .pack(.gold), .treasurePack]
        }
    }

    var isMarathon: Bool {
        guard let end = state.marathonEnds else { return false }
        return now() < end
    }

    /// Next step to reach, nil when all are paid.
    var marathonNext: Int? {
        state.marathonPaid < balance.marathonSteps.count ? state.marathonPaid : nil
    }

    /// Today's window is still closed and opens with the next paid generator tap.
    var marathonWaiting: Bool {
        state.level >= balance.marathonLevel && now().utcDay > state.marathonDay
    }

    /// Opens today's window on the first paid generator tap of the day from the unlock level
    /// (r10: it used to open on the first launch and ran out while the player was away).
    internal func refreshMarathon() {
        let day = now().utcDay
        // only forward: turning the clock back never restarts a finished day (r5)
        guard state.level >= balance.marathonLevel, day > state.marathonDay else { return }
        state.marathonDay = day
        state.marathonEnds = now().addingTimeInterval(balance.marathonLength)
        state.marathonSpent = 0
        state.marathonPaid = 0
        events.append(.marathonStarted)
    }

    internal func marathonSpend(_ energy: Int) {
        guard isMarathon, energy > 0 else { return }
        state.marathonSpent += energy
        while let k = marathonNext, state.marathonSpent >= balance.marathonSteps[k] {
            for r in Game.marathonRewards(step: k) { pay(r, mult: 1) }
            state.marathonPaid += 1
            events.append(.marathonStep(k))
        }
    }

    /// Boost values the player may pick now (always starts with 1).
    var boostOptions: [Int] {
        [1] + balance.boostLevels.filter { state.level >= $0.value }.map(\.key).sorted()
    }

    /// Drops the boost to the biggest one the player can pay for now (never blocks a tap).
    func fitBoost() {
        while state.spawnBoost > 1, state.energy < state.spawnBoost {
            let lower = boostOptions.filter { $0 < state.spawnBoost }.max() ?? 1
            state.spawnBoost = lower
        }
    }

    /// Cycle ×1 → ×2 → ×4 → ×8 → ×1 among the unlocked ones.
    @discardableResult
    func cycleBoost() -> Int {
        let opts = boostOptions
        let i = opts.firstIndex(of: state.spawnBoost) ?? 0
        state.spawnBoost = opts[(i + 1) % opts.count]
        return state.spawnBoost
    }
}
