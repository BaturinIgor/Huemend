import Foundation

/// Краскопад: капля падает через 10 рядов гвоздиков, на каждом уходит влево или вправо 50/50,
/// и попадает в одну из 11 лунок. Шанс лунки k = C(10, k) / 1024: края по 0,1%.
/// Ядро выдает весь путь, чтобы интерфейс проиграл именно его.
public enum Drip {
    public static let rows = 10
    /// Лунки слева направо: левый край - джекпот, правый - алмазный конверт.
    public static let slots: [Prize] = [
        .jackpot, .pack(.gold), .energy(60), .gems(10), .energy(20), .coins(120),
        .energy(20), .gems(10), .chest(.energy, 2), .pack(.silver), .pack(.diamond)
    ]

    static func binomial(_ n: Int, _ k: Int) -> Int {
        var r = 1
        for i in 0..<k { r = r * (n - i) / (i + 1) }
        return r
    }

    /// Шансы лунок для экрана «i».
    public static var odds: [(prize: Prize, percent: Double)] {
        let total = Double(1 << rows)
        return slots.enumerated().map { ($0.element, Double(binomial(rows, $0.offset)) * 100 / total) }
    }
}

extension Game {
    /// Бросает каплю (на неделе краскопада). Путь: true - вправо. Лунка = число шагов вправо.
    @discardableResult
    public func dropPaint(bet: Int = 1) -> (path: [Bool], slot: Int)? {
        events = []
        tick()
        guard payForPlay(.drip, bet: bet) else { return nil }
        state.playsSinceJackpot += 1
        let pity = state.playsSinceJackpot >= MiniGames.jackpotPity
        let path: [Bool]
        if pity {
            path = [Bool](repeating: false, count: Drip.rows)
        } else {
            path = (0..<Drip.rows).map { _ in Bool.random(using: &rng) }
        }
        let slot = path.filter { $0 }.count
        events.append(.paintDropped(path: path, slot: slot, bet: bet))
        grantPrize(Drip.slots[slot], bet: pity ? 1 : bet)
        recordPlay(bet: bet)
        return (path, slot)
    }
}
