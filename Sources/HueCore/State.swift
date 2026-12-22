import Foundation

/// Сохранение игрока. Новые поля добавлять с значением по умолчанию и через decodeIfPresent.
public struct GameState: Codable, Equatable {
    public var cells: [Piece?]
    public var installedAt: Date
    public var energy: Int
    public var energyUpdatedAt: Date
    public var coins: Int
    public var gems: Int
    public var stars: Int
    public var xp: Int = 0
    public var level: Int = 1

    public var orders: [Order] = []
    public var nextOrderId: Int = 1
    public var ordersTotal: Int = 0
    /// День (номер дня UTC), за который уже выдан большой заказ.
    public var bigOrderDay: Int = Int.min
    /// День UTC, когда куплен второй большой заказ за кристаллы.
    public var bigOrderExtraDay: Int = Int.min

    /// Склад: что угодно подвижное (предметы, сундуки, подарки, генераторы, капли).
    public var storage: [Piece] = []
    public var storageSize: Int

    /// Лучшая собранная ступень по цепочкам: от нее зависит сложность заказов.
    public var bestTier: [String: Int] = [:]
    public var unlockedChains: [String] = []
    /// Генераторы, которым не хватило места: встанут, когда место появится.
    public var pendingGenerators: [String] = []
    public var mergesTotal: Int = 0

    /// Альбом: найденные предметы ("paint#3") и цепочки, за полную коллекцию которых забрана награда.
    public var discovered: [String] = []
    public var chainRewardsClaimed: [String] = []

    /// Комбо и раж.
    public var combo: Double = 0
    public var lastMergeAt: Date?
    public var frenzyUntil: Date?

    /// Сюрпризы: когда придут следующие пиньята и гость.
    public var nextPinataAt: Date
    public var nextVisitorAt: Date
    public var visitorsFed: Int = 0

    /// Локации: текущая (индекс в каталоге) и починенные объекты ("square/fountain").
    public var locationIndex: Int = 0
    public var restored: [String] = []
    /// «Золотая долина»: gilded objects ("square/fountain"), in the order they were gilded.
    public var gilded: [String] = []
    /// Added to the energy bar's size by gilded locations.
    public var energyCapBonus: Int = 0

    /// Текущая гонка красок (nil - не идет или еще не началась у игрока).
    public var race: RaceState?
    public var lastRaceIndex: Int?

    /// Мини-игры недели: кисти в запасе, сыграно за все время (с учетом ставок), выданные вехи,
    /// счетчик до гарантии джекпота, позиция и круг на тропе.
    public var brushes: Int = 5
    public var playsTotal: Int = 0
    public var playMilestones: Int = 0
    public var playsSinceJackpot: Int = 0
    public var trailPos: Int = 0
    public var trailLap: Int = 0

    /// Задания дня.
    public var questDay: Int = Int.min
    public var quests: [Quest] = []
    public var questChestClaimed = false
    public var questStreak: Int = 0
    /// Real time of the last chest: a clock moved forward can't farm the 7-day chest.
    public var questClaimedAt: Date?

    /// Альбом месяца: номер месяца, карточки (id -> сколько), конверты в запасе, звезды дублей.
    public var albumMonth: Int = -1
    public var cards: [String: Int] = [:]
    public var packs: [String: Int] = [:]
    public var dupeStars: Int = 0
    public var jokers: Int = 0
    public var setsClaimed: [Int] = []
    public var albumClaimed = false
    public var packsSinceNew: Int = 0
    /// Gold or diamond packs opened since the last golden (5★) card: drives the gold pity.
    public var packsSinceGold: Int = 0
    /// Treasure packs (event-only special cards, Igor Dec 21): opened since the last diamond card.
    public var treasureSinceDiamond: Int = 0
    public var treasureClaimed = false

    /// Лавка: слоты, когда обновится сама, день бесплатного обновления; энергия за монеты; декор.
    public var market: [MarketSlot] = []
    public var marketRefreshAt: Date?
    public var marketFreeRefreshDay: Int = Int.min
    public var marketPaidRefreshes: Int = 0
    public var coinEnergyDay: Int = Int.min
    public var coinEnergyBought: Int = 0
    public var decor: [String: Int] = [:]
    /// Workshop level of each chain's generators (coin sink, Igor Dec 21): 0…5.
    public var genLevels: [String: Int] = [:]
    /// «Зимние огни»: season (year of Dec 26) the event was opened for, lights, paid steps, pass.
    public var winterSeason: Int?
    public var winterLights: Int = 0
    public var winterPaid: Int = 0
    /// Bonus steps paid after the top of the track.
    public var winterTail: Int = 0
    public var winterPass = false
    public var winterMelted = false
    /// Valley workshops: per villager level + batch start, goods in stock, courier crates.
    public var workshops: [String: WorkshopState] = [:]
    public var goods: [String: Int] = [:]
    public var deliveries: [Delivery] = []
    public var nextDeliveryId: Int = 0
    public var deliveriesDone: Int = 0
    public var courierUntil: Date?
    /// Coin fountain (monthly): coins thrown in, steps paid.
    public var fountainMonth: Int = -1
    public var fountainCoins: Int = 0
    public var fountainPaid: Int = 0
    /// Wardrobe: owned outfits ("willow#0") and what each villager wears.
    public var outfits: [String] = []
    public var wearing: [String: Int] = [:]
    /// Wardrobe collection gifts already claimed (indices into Wardrobe.steps).
    public var wardrobeGifts: [Int] = []
    /// Paint studio: current painting, its filled areas, paint fills per colour, finished paintings, frames.
    public var paintIndex: Int = 0
    public var paintFilled: [Int] = []
    public var paint: [Int] = [5, 5, 5, 5, 5, 5]
    public var paintingsDone: [Int] = []
    public var frames: [String: Int] = [:]
    /// Lucky jar tickets used today.
    public var lotteryDay: Int = -1
    public var lotteryToday: Int = 0
    public var lotteryLuck: Int = 0
    public var adEnergyDay: Int = -1
    public var adEnergyToday: Int = 0

    /// Магазин и донат.
    public var purchased: [String] = []
    /// Plum's outfit shown in the helper ("chef", "royal"…), nil = default fox.
    public var equippedSkin: String?
    public var grantedTransactions: [String] = []
    public var firstPurchaseDone = false
    public var piggyGems: Int = 0
    /// Generator boost ×1/×2/×4/×8: energy per tap, the item comes out log2(boost) tiers higher.
    public var spawnBoost: Int = 1
    /// Energy marathon: daily window, energy spent in it, steps already paid.
    public var marathonDay: Int = Int.min
    public var marathonEnds: Date? = nil
    public var marathonSpent: Int = 0
    public var marathonPaid: Int = 0
    /// Gift ladder (sandwich offer): window start (UTC day) and the next step to take.
    public var ladderDay: Int = Int.min
    public var ladderStep: Int = 0
    /// «1+1»: UTC day of the purchase; the free copy is claimable from the next day.
    public var onePlusDay: Int? = nil
    public var onePlusClaimed: Bool = false
    /// Growing reward: paid purchases inside a 24 h window, each adds a bigger bonus.
    public var buyChainStart: Date? = nil
    public var buyChainCount: Int = 0
    /// Breeze refill (r5 "the board empties"): UTC day and free drops given that day.
    public var breezeDay: Int = Int.min
    public var breezeCount: Int = 0
    /// Rushes earned by merging today (UTC day): each next one fills slower.
    public var frenzyDay: Int = Int.min
    public var frenzyCount: Int = 0
    /// Daily gift calendar: UTC day of the last gift and gifts taken so far.
    public var calendarDay: Int = Int.min
    public var calendarStep: Int = 0
    public var vipUntil: Date?
    public var luckyBoostUntil: Date?
    public var passSeason: Int = 0
    public var passPoints: Int = 0
    public var passPremium = false
    public var passClaimedFree: [Int] = []
    public var passClaimedPremium: [Int] = []
    /// Когда показывали оффер (id -> дата), чтобы не надоедать.
    public var offerShownAt: [String: Date] = [:]

    public init(cells: [Piece?], installedAt: Date, energy: Int, coins: Int, gems: Int, storageSize: Int,
                nextPinataAt: Date, nextVisitorAt: Date) {
        self.cells = cells
        self.installedAt = installedAt
        self.energy = energy
        self.energyUpdatedAt = installedAt
        self.coins = coins
        self.gems = gems
        self.stars = 0
        self.storageSize = storageSize
        self.nextPinataAt = nextPinataAt
        self.nextVisitorAt = nextVisitorAt
    }

    public func encoded() throws -> Data {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .secondsSince1970
        return try e.encode(self)
    }

    public static func decoded(_ data: Data) throws -> GameState {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .secondsSince1970
        if let s = try? d.decode(GameState.self, from: data) { return s }
        // Migration: an older save lacks fields added later. Overlay the saved keys on a fresh
        // state so nothing the player earned is lost and new fields get their defaults.
        let fresh = try Game.newState(catalog: .standard, balance: Balance(), now: Date()).encoded()
        guard var base = try JSONSerialization.jsonObject(with: fresh) as? [String: Any],
              let saved = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return try d.decode(GameState.self, from: data)
        }
        // every saved key, including optionals a fresh state leaves out (r5 QA: vipUntil, race… were lost)
        for (k, v) in saved { base[k] = v }
        if let s = try? d.decode(GameState.self, from: JSONSerialization.data(withJSONObject: base)) { return s }
        // A field changed type: keep the keys that still decode one by one.
        var merged = try JSONSerialization.jsonObject(with: fresh) as! [String: Any]
        for (k, v) in saved {
            var trial = merged
            trial[k] = v
            if (try? d.decode(GameState.self, from: JSONSerialization.data(withJSONObject: trial))) != nil { merged = trial }
        }
        return try d.decode(GameState.self, from: JSONSerialization.data(withJSONObject: merged))
    }
}

/// Детерминированный генератор случайных чисел: тесты и симулятор задают зерно.
public struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

extension Date {
    /// Номер дня UTC: для ежедневных вещей.
    public var utcDay: Int { Int(floor(timeIntervalSince1970 / 86400)) }
}
