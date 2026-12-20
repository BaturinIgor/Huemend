import Foundation

/// Числа баланса. Потом переедут в Remote Config.
public struct Balance: Equatable {
    public var cols = 7
    public var rows = 9

    // Энергия
    public var energyMax = 100
    public var energyRegen: TimeInterval = 120
    /// Первые дни без стены энергии: восстановление в разы быстрее.
    public var graceDuration: TimeInterval = 3 * 24 * 3600
    public var graceRegen: TimeInterval = 45
    public var levelUpEnergy = 50
    public var levelUpGems = 3

    // Генераторы
    /// На каждую ступень генератора шанс выдать предмет на ступень выше.
    public var generatorUpgradeChance = 0.12
    /// Шанс, что вместо предмета выпадет подарок-загадка.
    public var giftDropChance = 0.03

    // Слияния
    public var luckyChance = 0.04
    /// Шкала комбо: слияния в пределах окна добавляют очки, полная шкала включает раж.
    public var comboWindow: TimeInterval = 2.5
    public var comboPerMerge = 0.08
    public var comboChainBonus = 0.04
    public var frenzyDuration: TimeInterval = 20

    // Сюрпризы
    /// Breeze refill: below this share of the open board in use, free tier-0 drops arrive.
    public var breezeFill: Double = 0.4
    public var breezeEvery: TimeInterval = 8
    public var breezeDaily: Int = 40
    public var pinataInterval: TimeInterval = 12 * 60
    public var pinataHits = 3
    public var pinataDrops = 4
    public var visitorInterval: TimeInterval = 15 * 60
    public var visitorStay: TimeInterval = 180
    public var visitorGems = 3
    public var startFogLayers = 2
    /// Boxes in the top locked rows open by player level, so the board unfolds over 1–2 weeks
    /// (Igor, Dec 20): row 0 → level 11 (~day 10), row 1 → 8 (~day 4), row 2 → 5 (day 1–2). Row 3 is ice.
    /// Пузырь с копией: шанс после слияния в предмет 3-й ступени и выше, время жизни, цена.
    public var bubbleChance = 0.05
    public var bubbleLife: TimeInterval = 60
    public var bubbleMinTier = 3
    public var bubbleMinLevel = 3
    /// Boost ×2/×4/×8 opens at these levels (Igor, Dec 20).
    public var boostLevels: [Int: Int] = [2: 8, 4: 15, 8: 25]
    /// Energy marathon: from this level, once a day, this long, steps by energy spent.
    public var marathonLevel = 6
    public var marathonLength: TimeInterval = 5 * 3600
    public var marathonSteps = [100, 250, 500, 750, 1000]
    public var boxRowLevels = [11, 8, 5]

    // Заказы
    public var orderSlots = 4
    public var bigOrderGiftTier = 2
    public var storageSize = 4

    // Старт
    public var startGems = 30
    public var startCoins = 100

    // Опыт: xpBase * уровень^2 до следующего уровня
    public var xpBase = 10

    public init() {}

    public var cellCount: Int { cols * rows }
    public func xpToNext(level: Int) -> Int { xpBase * level * level }
}
