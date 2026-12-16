import Foundation

/// Сектор колеса красок. Награда умножается на ставку.
public enum WheelPrize: Equatable {
    case coins(Int)
    case energy(Int)
    case gems(Int)
    case chest(ChestKind, Int)
    case pack(PackKind)
    /// 0,1%: 5000 энергии, алмазный конверт, золотая карточка, эксклюзивный скин.
    case jackpot
}

public struct WheelSector: Equatable {
    public let prize: WheelPrize
    /// Вес в тысячных: сумма всех весов 1000, шанс = вес / 10 %.
    public let weight: Int
}

/// Колесо красок: прокрутки копятся от заказов, пиньяты, заданий и продаются.
/// Ставка ×1/×2/×3/×5 тратит столько же прокруток и умножает награду.
/// Вехи по числу прокруток: 5, 10, 25, 50, 100, 250, 500, 1000, дальше каждые 100.
/// Шансы обязательно показываются в игре (App Store 3.1.1: платные случайные награды).
public enum Wheel {
    public static let bets = [1, 2, 3, 5]
    public static let spinCap = 50
    /// После стольких прокруток без джекпота следующая дает джекпот.
    public static let jackpotPity = 1000
    public static let jackpotEnergy = 5000

    public static let sectors: [WheelSector] = [
        WheelSector(prize: .coins(100), weight: 220),
        WheelSector(prize: .energy(20), weight: 200),
        WheelSector(prize: .coins(300), weight: 120),
        WheelSector(prize: .energy(50), weight: 110),
        WheelSector(prize: .gems(5), weight: 90),
        WheelSector(prize: .chest(.energy, 1), weight: 70),
        WheelSector(prize: .pack(.copper), weight: 60),
        WheelSector(prize: .gems(15), weight: 40),
        WheelSector(prize: .pack(.silver), weight: 35),
        WheelSector(prize: .chest(.gems, 1), weight: 25),
        WheelSector(prize: .energy(200), weight: 15),
        WheelSector(prize: .pack(.gold), weight: 14),
        WheelSector(prize: .jackpot, weight: 1)
    ]

    /// Таблица шансов для экрана «i»: сектор и шанс в процентах.
    public static var odds: [(prize: WheelPrize, percent: Double)] {
        let total = Double(sectors.reduce(0) { $0 + $1.weight })
        return sectors.map { ($0.prize, Double($0.weight) * 100 / total) }
    }

    public static let firstMilestones = [5, 10, 25, 50, 100, 250, 500, 1000]

    /// Порог вехи номер n (с 0).
    public static func milestone(_ n: Int) -> Int {
        n < firstMilestones.count ? firstMilestones[n] : 1000 + (n - firstMilestones.count + 1) * 100
    }

    /// Награда вехи n: растет до 1000 прокруток, дальше ровная, каждая 5-я после 1000 с декором.
    public static func milestoneReward(_ n: Int) -> (energy: Int, gems: Int, giftTier: Int?, pack: PackKind?, decor: Bool) {
        if n < firstMilestones.count {
            return (energy: 30 + n * 40, gems: 3 + n * 4, giftTier: n >= 3 ? min(3, n / 2) : nil,
                    pack: n >= 4 ? (n >= 7 ? .diamond : .gold) : .copper, decor: n == firstMilestones.count - 1)
        }
        let k = n - firstMilestones.count + 1
        return (energy: 200, gems: 25, giftTier: 2, pack: k % 5 == 0 ? .diamond : .silver, decor: k % 5 == 0)
    }
}

extension Game {
    /// Прокрутки капают сами, но не выше потолка (покупка может поднять выше).
    func addSpins(_ n: Int, capped: Bool = true) {
        guard n > 0 else { return }
        if capped {
            guard state.spins < Wheel.spinCap else { return }
            state.spins = min(Wheel.spinCap, state.spins + n)
        } else {
            state.spins += n
        }
    }

    /// Прокрутка со ставкой bet. Возвращает номер выпавшего сектора (nil - не хватает прокруток).
    @discardableResult
    public func spinWheel(bet: Int = 1) -> Int? {
        events = []
        tick()
        guard Wheel.bets.contains(bet), state.spins >= bet else { return nil }
        state.spins -= bet
        state.spinsSinceJackpot += bet
        let index: Int
        if let jp = Wheel.sectors.firstIndex(where: { $0.prize == .jackpot }), state.spinsSinceJackpot >= Wheel.jackpotPity {
            index = jp
        } else {
            index = rollSector()
        }
        if Wheel.sectors[index].prize == .jackpot { state.spinsSinceJackpot = 0 }
        events.append(.wheelSpun(sector: index, bet: bet))
        grantWheelPrize(Wheel.sectors[index].prize, bet: bet)
        state.spinsTotal += bet
        while state.spinsTotal >= Wheel.milestone(state.spinMilestones) {
            let n = state.spinMilestones
            state.spinMilestones += 1
            let r = Wheel.milestoneReward(n)
            addEnergy(r.energy)
            state.gems += r.gems
            if let t = r.giftTier { placeOrPend(.gift(t)) }
            if let p = r.pack { givePack(p) }
            if r.decor {
                let id = "decor_wheel_\(n)"
                if !state.purchased.contains(id) { state.purchased.append(id) }
            }
            events.append(.spinMilestone(n, threshold: Wheel.milestone(n)))
        }
        progressQuest(.spin, 1)
        return index
    }

    func rollSector() -> Int {
        let total = Wheel.sectors.reduce(0) { $0 + $1.weight }
        var x = Int.random(in: 0..<total, using: &rng)
        for (i, s) in Wheel.sectors.enumerated() {
            if x < s.weight { return i }
            x -= s.weight
        }
        return 0
    }

    func grantWheelPrize(_ prize: WheelPrize, bet: Int) {
        switch prize {
        case .coins(let n): state.coins += n * bet
        case .energy(let n): addEnergy(n * bet)
        case .gems(let n): state.gems += n * bet
        case .chest(let kind, let tier):
            // ставка поднимает ступень сундука, ×2 и ×5 дают два сундука
            let t = min(2, tier + (bet >= 3 ? 1 : 0))
            for _ in 0..<((bet == 2 || bet == 5) ? 2 : 1) { placeOrPend(.chest(kind, t)) }
        case .pack(let kind):
            givePack(kind, count: bet)
        case .jackpot:
            addEnergy(Wheel.jackpotEnergy * bet)
            givePack(.diamond, count: bet)
            refreshAlbum()
            if let gold = Album.allCards.filter({ $0.stars == 5 && cardCount($0.id) == 0 }).randomElement(using: &rng) {
                state.cards[gold.id] = 1
                checkAlbumRewards()
            }
            if !state.purchased.contains("skin_jackpot") { state.purchased.append("skin_jackpot") }
            events.append(.jackpot)
        }
    }
}
