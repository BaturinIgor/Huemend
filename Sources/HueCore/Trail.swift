import Foundation

/// Тропа Плюм: бросок двух кубиков двигает Плюм по кругу из 24 клеток.
public enum Trail {
    public static let cells: [Prize] = [
        .energy(5), .coins(50), .energy(5), .chest(.coins, 0), .gems(2), .energy(8),
        .gift(0), .coins(80), .brushes(2), .energy(10), .chest(.energy, 0), .luck,
        .coins(120), .gems(2), .energy(12), .chest(.gems, 0), .pack(.copper), .coins(150),
        .gift(1), .energy(15), .gems(3), .chest(.energy, 0), .pack(.silver), .gems(5)
    ]
    /// Бонус за пройденный круг.
    /// round 11: a roll is worth about 10 energy and 1 gem with the lap (was 21 and 2.7)
    public static let lapEnergy = 20
    public static let lapGems = 1
}

extension Game {
    /// Бросок кубиков (на неделе тропы). Возвращает false, если нельзя.
    @discardableResult
    public func rollDice(bet: Int = 1) -> Bool {
        events = []
        tick()
        guard payForPlay(.trail, bet: bet) else { return false }
        let a = Int.random(in: 1...6, using: &rng)
        let b = Int.random(in: 1...6, using: &rng)
        let count = Trail.cells.count
        let newPos = state.trailPos + a + b
        state.trailPos = newPos % count
        events.append(.diceRolled(a, b, bet: bet, cell: state.trailPos))
        if newPos >= count {
            state.trailLap += 1
            addEnergy(Trail.lapEnergy * bet)
            state.gems += Trail.lapGems * bet
            events.append(.lapCompleted(state.trailLap))
        }
        grantPrize(Trail.cells[state.trailPos], bet: bet)
        recordPlay(bet: bet)
        return true
    }
}
