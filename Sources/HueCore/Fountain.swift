import Foundation

/// «Монетный фонтан» (coin sink, Igor Dec 21): throw coins in, the fountain fills up and pays
/// chests on the way; the top step pays a treasure pack. Resets every month.
public enum Fountain {
    public static let minLevel = 11
    public static let throwSizes = [100, 500, 2000]
    /// Coins thrown in (cumulative) for each step.
    public static let steps = [500, 1500, 3000, 5000, 8000, 12000, 18000, 25000]

    public static func rewards(step: Int) -> [OrderReward] {
        switch step {
        case 0: return [.energy(30)]
        case 1: return [.chest(.energy, 0)]
        case 2: return [.gems(10), .pack(.copper)]
        case 3: return [.chest(.gems, 1)]
        case 4: return [.pack(.silver), .energy(80)]
        case 5: return [.gems(30), .rainbow]
        case 6: return [.pack(.gold), .chest(.energy, 2)]
        default: return [.gems(60), .treasurePack]
        }
    }

    public static func month(of d: Date, calendar: Calendar = .current) -> Int {
        let c = calendar.dateComponents([.year, .month], from: d)
        return (c.year ?? 0) * 12 + (c.month ?? 1)
    }
}

/// «Гардероб жителей» (coin sink): two outfits per villager (winter, party) for coins; the villager
/// wears the chosen one on the order strip. Owning every outfit: +5 % coins from orders.
public enum Wardrobe {
    public static let minLevel = 14
    public static let prices = [2500, 6000]
    public static let fullSetBonus = 5
    /// Collection steps (Igor Dec 21): owning N outfits gives a lasting coin bonus on orders
    /// (the bonus of the highest step reached, not a sum) and a one-time gift to claim.
    public struct Step: Equatable { public let count: Int; public let bonus: Int; public let gift: [OrderReward] }
    public static let steps: [Step] = [
        Step(count: 3, bonus: 1, gift: [.gems(20)]),
        Step(count: 6, bonus: 2, gift: [.chest(.energy, 1)]),
        Step(count: 10, bonus: 3, gift: [.gems(50), .pack(.silver)]),
        Step(count: 16, bonus: fullSetBonus, gift: [.pack(.gold), .treasurePack]),
    ]
    public static func id(_ v: String, _ k: Int) -> String { "\(v)#\(k)" }
}

public extension Game {
    var fountainOpen: Bool { state.level >= Fountain.minLevel }
    var fountainNext: Int? { state.fountainPaid < Fountain.steps.count ? state.fountainPaid : nil }
    /// 0 dry, 1 half full, 2 golden (all steps done).
    var fountainStage: Int {
        state.fountainPaid >= Fountain.steps.count ? 2 : (state.fountainPaid >= 3 ? 1 : 0)
    }

    internal func refreshFountain() {
        let m = Fountain.month(of: now())
        guard state.fountainMonth != m else { return }
        state.fountainMonth = m
        state.fountainCoins = 0
        state.fountainPaid = 0
    }

    /// Throws `amount` coins (capped at what the last step still needs). Returns steps reached.
    @discardableResult
    func throwCoins(_ amount: Int) -> [Int] {
        events = []
        refreshFountain()
        guard fountainOpen, let last = Fountain.steps.last, state.fountainCoins < last else { return [] }
        let n = min(amount, last - state.fountainCoins)
        guard n > 0, pay(n, .coins) else { return [] }
        state.fountainCoins += n
        var reached: [Int] = []
        while let k = fountainNext, state.fountainCoins >= Fountain.steps[k] {
            for r in Fountain.rewards(step: k) { pay(r, mult: 1) }
            state.fountainPaid += 1
            reached.append(k)
        }
        return reached
    }

    var wardrobeOpen: Bool { state.level >= Wardrobe.minLevel }
    func ownsOutfit(_ v: String, _ k: Int) -> Bool { state.outfits.contains(Wardrobe.id(v, k)) }

    @discardableResult
    func buyOutfit(_ v: String, _ k: Int) -> Bool {
        events = []
        guard wardrobeOpen, Wardrobe.prices.indices.contains(k), !ownsOutfit(v, k),
              pay(Wardrobe.prices[k], .coins) else { return false }
        state.outfits.append(Wardrobe.id(v, k))
        state.wearing[v] = k
        return true
    }

    /// k = nil takes the outfit off.
    func wear(_ v: String, _ k: Int?) {
        if let k { guard ownsOutfit(v, k) else { return }; state.wearing[v] = k } else { state.wearing[v] = nil }
    }

    var outfitCount: Int { state.outfits.count }
    /// Index of the highest collection step reached, nil before the first.
    var wardrobeStep: Int? { Wardrobe.steps.lastIndex { outfitCount >= $0.count } }
    func wardrobeGiftReady(_ i: Int) -> Bool {
        Wardrobe.steps.indices.contains(i) && outfitCount >= Wardrobe.steps[i].count && !state.wardrobeGifts.contains(i)
    }
    @discardableResult
    func claimWardrobeGift(_ i: Int) -> Bool {
        events = []
        guard wardrobeGiftReady(i) else { return false }
        state.wardrobeGifts.append(i)
        for r in Wardrobe.steps[i].gift { pay(r, mult: 1) }
        return true
    }

    var wardrobeComplete: Bool {
        Workshops.order.allSatisfy { v in Wardrobe.prices.indices.allSatisfy { ownsOutfit(v, $0) } }
    }
    /// Percent added to order coins.
    var wardrobeBonus: Int { wardrobeStep.map { Wardrobe.steps[$0].bonus } ?? 0 }
}
