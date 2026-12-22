import Foundation

/// Гонка красок: 3 дня из каждых 4 игрок набирает очки за заказы и проходит 12 ступеней.
/// На каждой третьей ступени сундук: медный, серебряный, золотой, алмазный.
/// Алмазный рассчитан примерно на двойной бесплатный запас энергии: без кристаллов на энергию
/// или накопленных сундуков энергии он почти недостижим.
public struct RaceState: Codable, Equatable {
    /// Номер гонки (день UTC / длина цикла).
    public let index: Int
    public let endsAt: Date
    public var points: Int = 0
    /// Сколько ступеней уже выдано.
    public var stepsGiven: Int = 0

    public init(index: Int, endsAt: Date) {
        self.index = index
        self.endsAt = endsAt
    }
}

/// Награда ступени гонки.
public struct RaceReward: Equatable {
    public var energy = 0
    public var coins = 0
    public var gems = 0
    public var giftTier: Int?
    public var chests: [Piece] = []
    /// Эксклюзив алмазного сундука: генератор высшей ступени и скин.
    public var topGenerator = false
    public var skin: String?
    public var chest: RaceChest?
}

public enum Race {
    public static let cycleDays = 4
    public static let activeDays = 3
    /// С какого уровня игрок участвует (первые дни он учится и так получает много).
    public static let minLevel = 7
    /// Пороги очков 12 ступеней. Сундуки на ступенях 3, 6, 9, 12.
    /// round 11 bots: an everyday player makes ~2400 points a day, so the old top (3500) fell on day 2
    /// for everybody. Copper is for a 10-minutes-a-day player, silver for a casual one, gold for an
    /// everyday one, diamond needs about 1.6 times an everyday player's three days (strong players, or energy
    /// bought for saved gems).
    /// Bots v4 (30 days): copper 69 % of a 2×5-minute novice's races, silver 61 % of a 3×8 novice's, gold 85 % of
    /// an everyday player's (diamond 15 %), diamond 86 % of a strong one's; copper and silver came down a little.
    /// Bots v6 (45 days): after the free gems were trimmed a 3×8 novice ended a race at step 6.0 on average and
    /// took silver in 67 % of races, so steps 4...8 came down a little; the chests' gold and diamond steps stay.
    public static let thresholds = [80, 250, 500, 850, 1200, 1600, 2500, 3700, 5200, 7000, 9000, 11500]

    public static func chest(atStep step: Int) -> RaceChest? {
        switch step {
        case 2: return .copper
        case 5: return .silver
        case 8: return .gold
        case 11: return .diamond
        default: return nil
        }
    }

    public static func reward(step: Int) -> RaceReward {
        var r = RaceReward()
        r.chest = chest(atStep: step)
        switch r.chest {
        case .copper?:
            r.energy = 30; r.coins = 200; r.giftTier = 1
        case .silver?:
            r.energy = 60; r.coins = 500; r.gems = 5; r.giftTier = 2
            r.chests = [.chest(.energy, 0)]
        case .gold?:
            r.energy = 120; r.coins = 1000; r.gems = 20; r.giftTier = 3
            r.chests = [.chest(.energy, 1), .chest(.gems, 0)]
        case .diamond?:
            r.energy = 250; r.coins = 2500; r.gems = 60; r.giftTier = 3
            r.chests = [.chest(.energy, 2), .chest(.gems, 1), .chest(.coins, 2)]
            r.topGenerator = true
            r.skin = "painter_diamond"
        case nil where step >= 9:
            // предпоследние ступени: радужная капля
            r.energy = 40; r.chests = [.rainbow]
        case nil:
            // мелкие ступени чередуют энергию, монеты и подарок
            switch step % 3 {
            case 0: r.energy = 10 + step * 3
            default: r.coins = 100 + step * 40; r.chests = [.chest(.energy, 0)]
            }
        }
        return r
    }
}

/// A villager racing next to the player (round 12): no server, their points follow the clock.
public struct RaceRival: Equatable {
    public let villager: String
    public let points: Int
}

public extension Game {
    /// Four villagers run the same race: a slow one, a casual one, an everyday one and a champion.
    /// Their score depends only on the race number and the time passed, so it is the same after a restart.
    var raceRivals: [RaceRival] {
        guard let r = state.race else { return [] }
        let length = Double(Race.activeDays) * 86400
        let f = max(0, min(1, 1 - r.endsAt.timeIntervalSince(now()) / length))
        let names = ["willow", "mira", "toby", "bun", "pip", "brick", "plume", "gus"]
        // r12: the slowest rivals are within a novice's reach (a novice scores about 850), the champion is not
        let finals = [Race.thresholds[2], Race.thresholds[5], Race.thresholds[8], Race.thresholds[11]]
        return (0..<4).map { k in
            var h = UInt64(truncatingIfNeeded: r.index &* 31 &+ k &* 7919) &* 6364136223846793005 &+ 1442695040888963407
            h ^= h >> 33
            let jitter = 0.85 + Double(h % 300) / 1000
            let points = Int(Double(finals[k]) * jitter * pow(f, 0.9) / 10) * 10
            return RaceRival(villager: names[(abs(r.index) + k * 3) % names.count], points: points)
        }
    }

    /// The player's place among the five racers, 1 = first.
    var racePlace: Int {
        let mine = state.race?.points ?? 0
        return 1 + raceRivals.filter { $0.points > mine }.count
    }
}

extension Game {
    /// Очки заказа: сумма ценностей предметов (ступень t дает 2^t), большой заказ дня ×2.
    public static func racePoints(for order: Order) -> Int {
        order.needs.reduce(0) { $0 + $1.value } * (order.bigOfDay ? 2 : 1)
    }

    /// Идет ли сейчас окно гонки по календарю (без учета уровня игрока).
    public func raceWindow(at date: Date) -> (index: Int, endsAt: Date)? {
        let day = date.utcDay
        guard day % Race.cycleDays < Race.activeDays else { return nil }
        let index = day / Race.cycleDays
        let end = Date(timeIntervalSince1970: Double(index * Race.cycleDays + Race.activeDays) * 86400)
        return (index, end)
    }

    /// Начинает новую гонку, когда открылось окно, и закрывает старую.
    func refreshRace() {
        let t = now()
        if let r = state.race, r.endsAt <= t { state.race = nil }
        guard state.race == nil, state.level >= Race.minLevel, let w = raceWindow(at: t) else { return }
        if let last = state.lastRaceIndex, w.index <= last { return }  // a clock moved back never restarts a race
        state.lastRaceIndex = w.index
        state.race = RaceState(index: w.index, endsAt: w.endsAt)
        events.append(.raceStarted(endsAt: w.endsAt))
    }

    /// Следующий порог гонки и сколько до него не хватает.
    public var raceNext: (step: Int, need: Int)? {
        guard let r = state.race, r.stepsGiven < Race.thresholds.count else { return nil }
        return (r.stepsGiven, Race.thresholds[r.stepsGiven] - r.points)
    }

    /// Следующий сундук гонки и доля пути к нему от предыдущего сундука.
    public var raceNextChest: (chest: RaceChest, step: Int, progress: Double)? {
        guard let r = state.race else { return nil }
        guard let step = (r.stepsGiven..<Race.thresholds.count).first(where: { Race.chest(atStep: $0) != nil }),
              let chest = Race.chest(atStep: step) else { return nil }
        let from = step >= 3 ? Race.thresholds[step - 3] : 0
        let to = Race.thresholds[step]
        let progress = Double(r.points - from) / Double(to - from)
        return (chest, step, max(0, min(1, progress)))
    }

    func addRacePoints(_ points: Int) {
        refreshRace()
        guard var r = state.race, r.endsAt > now() else { return }
        r.points += points
        state.race = r
        while let r = state.race, r.stepsGiven < Race.thresholds.count, r.points >= Race.thresholds[r.stepsGiven] {
            let step = r.stepsGiven
            state.race?.stepsGiven += 1
            grantRaceReward(Race.reward(step: step))
            events.append(.raceStep(step, chest: Race.chest(atStep: step)))
        }
    }

    func grantRaceReward(_ r: RaceReward) {
        if r.energy > 0 { addEnergy(r.energy) }
        state.coins += r.coins
        state.gems += r.gems
        if let t = r.giftTier { placeOrPend(.gift(t)) }
        for c in r.chests { placeOrPend(c) }
        if r.topGenerator {
            let chain = state.unlockedChains.max { (state.bestTier[$0] ?? 0) < (state.bestTier[$1] ?? 0) } ?? "paint"
            placeOrPend(.generator(Generator(chain, (catalog.chain(chain)?.generatorTiers ?? 5) - 1)))
        }
        switch r.chest {
        case .copper?: givePack(.silver)
        case .silver?: givePack(.gold)
        case .gold?: givePack(.gold); givePack(.silver)
        case .diamond?: givePack(.diamond); giveTreasurePack()
        case nil: break
        }
        if let skin = r.skin, !state.purchased.contains("skin_" + skin) { state.purchased.append("skin_" + skin); state.equippedSkin = skin }
    }
}
