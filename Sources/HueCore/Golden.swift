import Foundation

/// «Золотая долина» (round 11): life after the eighth location. When the whole valley is restored,
/// its golden evening light comes back object by object: every one of the 64 objects is gilded for
/// stars plus coins, location by location, in the order they stand in the catalog. Each object pays a
/// small reward, each location a bigger one and +5 to the energy cap, the whole valley the top prize.
/// While the lap is open stars are kept for gilding; they turn into coins only when all is gilded.
///
/// Bots (round 11, 45 days): before this a strong free player had nothing to restore from day 11 and
/// piled a million coins by day 45; an everyday player finished on day 25.
public enum Golden {
    /// Small rewards, one per gilded object, in turn. Every object gives energy back: bots v6 showed that
    /// the lap took a strong free player's coins from the workshops and the energy wall met him in 42 % of
    /// sessions (20 % before the lap), so gilding feeds the next session a little (about 4 % of the energy
    /// an object costs to earn).
    public static let objectEnergy = 50
    public static let objectRewards: [[OrderReward]] = [
        [.energy(objectEnergy), .chest(.energy, 1)], [.energy(objectEnergy), .pack(.silver)],
        [.energy(objectEnergy), .gems(5)], [.energy(objectEnergy), .gift(3)]]
    public static func objectReward(number n: Int) -> [OrderReward] { objectRewards[max(0, n) % objectRewards.count] }
    /// A whole location in gold.
    public static let locationRewards: [OrderReward] = [.pack(.gold), .gems(40)]
    public static let locationEnergyCap = 5
    /// The whole valley in gold.
    public static let valleyRewards: [OrderReward] = [.treasurePack, .pack(.diamond), .gems(300)]
}

/// The next object to gild and what it costs and pays.
public struct GoldenTarget: Equatable {
    public let location: String
    public let locationIndex: Int
    public let object: String
    public let objectIndex: Int
    public let stars: Int
    public let coins: Int
    public let rewards: [OrderReward]
    /// This object completes its location / the whole valley.
    public let lastInLocation: Bool
    public let lastInValley: Bool
}

public extension Game {
    /// Stars and coins for one object of location `k` (0-based): 450 stars in the square … 800 at the
    /// lighthouse, coins go with the stars (Balance.golden…).
    func goldenPrice(location k: Int) -> (stars: Int, coins: Int) {
        let stars = balance.goldenStarsBase + balance.goldenStarsStep * max(0, k)
        return (stars, stars * balance.goldenCoinsPerStar)
    }

    /// The energy bar's size: the base plus what gilded locations added.
    var energyCap: Int { balance.energyMax + state.energyCapBonus }

    var goldenTotal: Int { catalog.locations.reduce(0) { $0 + $1.objects.count } }
    var goldenCount: Int { state.gilded.count }
    /// The lap is going: the valley is restored and not everything is gilded yet.
    var goldenOpen: Bool { valleyFinished && state.gilded.count < goldenTotal }
    var goldenFinished: Bool { valleyFinished && state.gilded.count >= goldenTotal }

    func isGilded(location: String, object: String) -> Bool {
        state.gilded.contains(restoredKey(location, object))
    }

    func gildedCount(_ location: String) -> Int {
        guard let loc = catalog.location(location) else { return 0 }
        return loc.objects.filter { isGilded(location: location, object: $0.id) }.count
    }

    /// Share of a location's objects in gold, 0...1: the opacity of its golden painting layer.
    func goldProgress(_ location: String) -> Double {
        guard let loc = catalog.location(location), !loc.objects.isEmpty else { return 0 }
        return Double(gildedCount(location)) / Double(loc.objects.count)
    }

    /// The next object in line, nil while the valley is not restored or when all is gilded.
    var nextGolden: GoldenTarget? {
        guard goldenOpen else { return nil }
        for (k, loc) in catalog.locations.enumerated() {
            guard let i = loc.objects.firstIndex(where: { !isGilded(location: loc.id, object: $0.id) }) else { continue }
            let left = loc.objects.filter { !isGilded(location: loc.id, object: $0.id) }.count
            return GoldenTarget(location: loc.id, locationIndex: k, object: loc.objects[i].id, objectIndex: i,
                                stars: goldenPrice(location: k).stars, coins: goldenPrice(location: k).coins,
                                rewards: Golden.objectReward(number: state.gilded.count),
                                lastInLocation: left == 1, lastInValley: state.gilded.count + 1 >= goldenTotal)
        }
        return nil
    }

    var canGild: Bool {
        guard let t = nextGolden else { return false }
        return state.stars >= t.stars && state.coins >= t.coins
    }

    /// Gilds the next object for stars and coins. Rewards are paid at once and named in the events.
    @discardableResult
    func gild() -> Bool {
        events = []
        guard let t = nextGolden, state.stars >= t.stars, state.coins >= t.coins else { return false }
        state.stars -= t.stars
        state.coins -= t.coins
        state.gilded.append(restoredKey(t.location, t.object))
        for r in t.rewards { pay(r, mult: 1) }
        events.append(.objectGilded(location: t.location, object: t.object, rewards: t.rewards))
        if t.lastInLocation {
            for r in Golden.locationRewards { pay(r, mult: 1) }
            state.energyCapBonus += Golden.locationEnergyCap
            events.append(.locationGilded(t.location, rewards: Golden.locationRewards))
        }
        if t.lastInValley {
            for r in Golden.valleyRewards { pay(r, mult: 1) }
            // nothing left to buy with stars: the rest turns into coins, like every star from now on
            state.coins += state.stars * balance.finishedStarCoins
            state.stars = 0
            events.append(.valleyGilded(rewards: Golden.valleyRewards))
        }
        addXP(t.stars * balance.restoreXpPerStar)
        return true
    }
}
