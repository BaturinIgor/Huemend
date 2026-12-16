import Foundation

/// Клетка тропы Плюм. Награда умножается на ставку броска.
public enum TrailCell: Equatable {
    case start
    case energy(Int)
    case coins(Int)
    case gems(Int)
    case chest(ChestKind, Int)
    case gift(Int)
    case dice(Int)
    /// Удача ×3 на 10 минут (ставка удлиняет время).
    case luck
    case jackpot
}

/// Тропа Плюм: кубики копятся от заказов, бросок двигает Плюм по кругу из 24 клеток.
/// Ставка ×1/×2/×3/×5 тратит столько же кубиков и во столько же раз умножает награду.
/// За круги - растущие награды, 10 кругов за сезон (неделю), на 10-м эксклюзивный декор.
public enum Trail {
    public static let bets = [1, 2, 3, 5]
    public static let diceCap = 50
    public static let lapsPerSeason = 10
    public static let seasonDays = 7

    public static let cells: [TrailCell] = [
        .start, .coins(50), .energy(10), .chest(.coins, 0), .gems(2), .energy(15),
        .gift(0), .coins(80), .dice(2), .energy(20), .chest(.energy, 0), .luck,
        .coins(120), .gems(3), .energy(25), .chest(.gems, 0), .dice(3), .coins(150),
        .gift(1), .energy(30), .gems(5), .chest(.energy, 1), .coins(200), .jackpot
    ]

    /// Награда за круг lap (с 1): растет к 10-му.
    public static func lapReward(_ lap: Int) -> (energy: Int, gems: Int, giftTier: Int?, decor: Bool) {
        (energy: 40 + lap * 20, gems: 5 + lap * 2, giftTier: lap % 3 == 0 ? min(3, lap / 3) : nil, decor: lap == lapsPerSeason)
    }
}

extension Game {
    public var trailSeason: Int { now().utcDay / Trail.seasonDays }

    /// Кубики капают сами, но не выше потолка (покупка может поднять выше).
    func addDice(_ n: Int, capped: Bool = true) {
        guard n > 0 else { return }
        if capped {
            guard state.dice < Trail.diceCap else { return }
            state.dice = min(Trail.diceCap, state.dice + n)
        } else {
            state.dice += n
        }
    }

    func refreshTrailSeason() {
        if state.trailSeason != trailSeason {
            state.trailSeason = trailSeason
            state.trailLap = 0
        }
    }

    /// Бросок двух кубиков со ставкой bet. Возвращает false, если кубиков не хватает.
    @discardableResult
    public func rollDice(bet: Int = 1) -> Bool {
        events = []
        tick()
        refreshTrailSeason()
        guard Trail.bets.contains(bet), state.dice >= bet else { return false }
        state.dice -= bet
        let a = Int.random(in: 1...6, using: &rng)
        let b = Int.random(in: 1...6, using: &rng)
        let count = Trail.cells.count
        let newPos = state.trailPos + a + b
        state.trailPos = newPos % count
        events.append(.diceRolled(a, b, bet: bet, cell: state.trailPos))
        if newPos >= count {
            state.trailLap += 1
            if state.trailLap <= Trail.lapsPerSeason {
                let r = Trail.lapReward(state.trailLap)
                addEnergy(r.energy)
                state.gems += r.gems
                if let t = r.giftTier { placeOrPend(.gift(t)) }
                if r.decor {
                    let id = "decor_trail_\(state.trailSeason % 4)"
                    if !state.purchased.contains(id) { state.purchased.append(id) }
                }
                events.append(.lapCompleted(state.trailLap))
            }
        }
        grantTrailCell(Trail.cells[state.trailPos], bet: bet)
        progressQuest(.dice, 1)
        return true
    }

    func grantTrailCell(_ cell: TrailCell, bet: Int) {
        switch cell {
        case .start: addEnergy(10 * bet)
        case .energy(let n): addEnergy(n * bet)
        case .coins(let n): state.coins += n * bet
        case .gems(let n): state.gems += n * bet
        case .chest(let kind, let tier):
            // ставка поднимает ступень сундука, сверх большой - еще сундуки
            let t = tier + (bet >= 3 ? 1 : 0)
            let copies = bet == 5 ? 2 : (bet == 2 ? 2 : 1)
            for _ in 0..<copies { placeOrPend(.chest(kind, min(2, t))) }
        case .gift(let tier):
            placeOrPend(.gift(min(3, tier + (bet >= 3 ? 1 : 0))))
            if bet == 5 { placeOrPend(.gift(min(3, tier + 1))) }
        case .dice(let n): addDice(n * bet, capped: false)
        case .luck:
            let from = max(now(), state.luckyBoostUntil ?? .distantPast)
            state.luckyBoostUntil = from.addingTimeInterval(600 * Double(bet))
        case .jackpot:
            state.gems += 25 * bet
            addEnergy(100 * bet)
            placeOrPend(.chest(.gems, 2))
        }
    }
}
