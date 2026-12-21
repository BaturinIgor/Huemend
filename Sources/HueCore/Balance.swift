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
    /// Bots (round 11): a lucky merge at any tier added a third to everything players made, so it
    /// is kept for small pieces only (the result of the ordinary merge is at most this tier).
    public var luckyChance = 0.03
    public var luckyMaxTier = 4
    /// Шкала комбо: слияния в пределах окна добавляют очки, полная шкала включает раж.
    /// Bots (round 11): the rush came 13 times in 10 minutes and gave a third of all pieces for free.
    /// Now it takes ~25 quick merges, and every next rush of the day takes as much again
    /// (25, 50, 75...), so it stays a treat: about one per visit.
    public var comboWindow: TimeInterval = 2.5
    public var comboPerMerge = 0.03
    public var comboChainBonus = 0.01
    public var frenzyFatigue = 1.0
    public var frenzyDuration: TimeInterval = 15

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
    public var visitorGems = 2
    public var startFogLayers = 2
    /// Boxes in the top locked rows open by player level, so the board unfolds over 1–2 weeks
    /// (Igor, Dec 20): row 0 → level 11 (~day 10), row 1 → 8 (~day 4), row 2 → 5 (day 1–2). Row 3 is ice.
    /// Пузырь с копией: шанс после слияния в предмет 3-й ступени и выше, время жизни, цена.
    public var bubbleChance = 0.05
    public var bubbleLife: TimeInterval = 60
    public var bubbleMinTier = 3
    public var bubbleMinLevel = 3
    /// Boost ×2/×4/×8 opens at these levels (Igor, Dec 20).
    public var boostLevels: [Int: Int] = [2: 8, 4: 16, 8: 22]
    /// Energy marathon: from this level, once a day, this long, steps by energy spent.
    public var marathonLevel = 9
    public var marathonLength: TimeInterval = 5 * 3600
    public var marathonSteps = [100, 250, 450, 700, 1000]
    public var boxRowLevels = [14, 10, 6]

    // Заказы
    /// Share of ordinary orders that carry a brush for the mini-game (the big order always has 3).
    public var orderBrushChance = 0.35
    /// The valley is finished: each star of an order is paid as this many coins.
    public var finishedStarCoins = 8
    public var orderSlots = 4
    public var bigOrderGiftTier = 2
    /// A second big order a day for gems (round 11 gem sink): bots showed an everyday player piling
    /// 3.7k free gems by day 45 with nothing to spend them on.
    public var extraBigOrderGems = 60
    public var extraBigOrderLevel = 6
    /// «Золотая долина»: stars for gilding one object of the first location, the step per location, and
    /// coins per star (an order pays about 30 coins per star, so 25 leaves a little for other sinks).
    public var goldenStarsBase = 450
    public var goldenStarsStep = 50
    public var goldenCoinsPerStar = 25
    public var storageSize = 4

    // Старт
    public var startGems = 30
    public var startCoins = 100

    // Опыт: xpBase * уровень^2 до следующего уровня
    public var xpBase = 10
    /// XP for each star spent on the valley (round 11: 2 → 1, since the star prices grew several times;
    /// the board rows at levels 6, 10 and 14 now open on days 1, 3-4 and 9-10 for an everyday player).
    public var restoreXpPerStar = 1

    public init() {}

    public var cellCount: Int { cols * rows }
    public func xpToNext(level: Int) -> Int { xpBase * level * level }
}
