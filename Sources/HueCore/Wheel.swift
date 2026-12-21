import Foundation

public struct WheelSector: Equatable {
    public let prize: Prize
    /// Вес в тысячных: сумма всех весов 1000, шанс = вес / 10 %.
    public let weight: Int
}

/// Колесо красок. Шансы обязательно показываются в игре (App Store 3.1.1).
public enum Wheel {
    public static let sectors: [WheelSector] = [
        // round 11: about 7 energy and 0.7 gems a spin (was 13.5 and 1.4)
        WheelSector(prize: .coins(150), weight: 340),
        WheelSector(prize: .energy(8), weight: 200),
        WheelSector(prize: .energy(15), weight: 110),
        WheelSector(prize: .gems(3), weight: 90),
        WheelSector(prize: .chest(.energy, 0), weight: 70),
        WheelSector(prize: .pack(.copper), weight: 60),
        WheelSector(prize: .gems(8), weight: 40),
        WheelSector(prize: .pack(.silver), weight: 35),
        WheelSector(prize: .chest(.gems, 0), weight: 25),
        WheelSector(prize: .energy(60), weight: 15),
        WheelSector(prize: .pack(.gold), weight: 14),
        WheelSector(prize: .jackpot, weight: 1)
    ]

    /// Таблица шансов для экрана «i».
    public static var odds: [(prize: Prize, percent: Double)] {
        let total = Double(sectors.reduce(0) { $0 + $1.weight })
        return sectors.map { ($0.prize, Double($0.weight) * 100 / total) }
    }
}

extension Game {
    /// Прокрутка колеса (на неделе колеса). Возвращает номер сектора или nil.
    @discardableResult
    public func spinWheel(bet: Int = 1) -> Int? {
        events = []
        tick()
        guard payForPlay(.wheel, bet: bet) else { return nil }
        state.playsSinceJackpot += 1
        let pity = state.playsSinceJackpot >= MiniGames.jackpotPity
        let jp = Wheel.sectors.firstIndex { $0.prize == .jackpot }!
        let index = pity ? jp : rollSector()
        events.append(.wheelSpun(sector: index, bet: bet))
        grantPrize(Wheel.sectors[index].prize, bet: pity ? 1 : bet)
        recordPlay(bet: bet)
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
}
