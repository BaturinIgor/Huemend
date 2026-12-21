import Foundation

/// Цвет краски предмета. Основные смешиваются в составные.
public enum PaintColor: String, Codable, CaseIterable {
    case red, yellow, blue, orange, green, purple

    public static let primaries: [PaintColor] = [.red, .yellow, .blue]
    public static let secondaries: [PaintColor] = [.orange, .green, .purple]

    /// Цвет результата слияния: одинаковые остаются, две разные основные дают составную,
    /// иначе остается цвет предмета, на который положили (b).
    public static func mix(_ a: PaintColor?, _ b: PaintColor?) -> PaintColor? {
        guard let a, let b else { return b ?? a }
        if a == b { return a }
        let pair: Set<PaintColor> = [a, b]
        if pair == [.red, .yellow] { return .orange }
        if pair == [.yellow, .blue] { return .green }
        if pair == [.red, .blue] { return .purple }
        return b
    }
}

/// Предмет: цепочка, ступень (0 - самая нижняя) и цвет (nil - натуральный).
/// Сливаются предметы одной цепочки и ступени любого цвета.
public struct Item: Codable, Hashable {
    public let chain: String
    public let tier: Int
    public let color: PaintColor?

    public init(_ chain: String, _ tier: Int, _ color: PaintColor? = nil) {
        self.chain = chain
        self.tier = tier
        self.color = color
    }

    /// Та же цепочка и ступень, цвет не важен.
    public func sameKind(_ other: Item) -> Bool { chain == other.chain && tier == other.tier }

    /// Ценность для заказов и продажи: каждая ступень вдвое дороже.
    public var value: Int { 1 << tier }
    /// Ключ для альбома: "paint#3".
    public var key: String { "\(chain)#\(tier)" }
}

/// Генератор: тап тратит энергию и выдает предметы своей цепочки.
public struct Generator: Codable, Hashable {
    public let chain: String
    public let tier: Int

    public init(_ chain: String, _ tier: Int) {
        self.chain = chain
        self.tier = tier
    }
}

/// Зверек-гость: просит предмет, ждет до срока, за угощение оставляет награду.
public struct Visitor: Codable, Hashable {
    public let kind: String
    public let wants: Item
    public let leavesAt: Date

    public init(kind: String, wants: Item, leavesAt: Date) {
        self.kind = kind
        self.wants = wants
        self.leavesAt = leavesAt
    }
}

/// Сундук на поле: что внутри.
public enum ChestKind: String, Codable, Hashable, CaseIterable {
    case energy, gems, coins
}

/// Сундуки гонки красок по порядку ступеней.
public enum RaceChest: Int, Codable, Hashable {
    case copper, silver, gold, diamond
}

/// Что лежит в клетке. Пустая клетка - nil.
public indirect enum Piece: Codable, Hashable {
    case item(Item)
    case generator(Generator)
    /// Подарок-загадка: сливается с таким же в подарок побольше, открывается тапом.
    case gift(Int)
    /// Серый туман: слияние рядом снимает слой. Под туманом может лежать награда.
    case fog(layers: Int, hidden: Piece?)
    /// Пиньята: слияния рядом бьют по ней, на нуле она лопается предметами.
    case pinata(hits: Int)
    /// Гость на поле.
    case visitor(Visitor)
    /// Сундук энергии, кристаллов или монет, ступень 0...2. Два одинаковых сливаются, тап открывает.
    case chest(ChestKind, Int)
    /// Радужная капля: положи на предмет - он станет на ступень выше (генераторы не поднимает).
    case rainbow
    /// Пузырь с копией предмета после слияния (жанровая классика): тап за кристаллы - предмет твой,
    /// иначе через минуту лопается.
    case bubble(Item, until: Date)

    public var item: Item? {
        if case .item(let i) = self { return i }
        return nil
    }

    /// Можно ли взять и перетащить.
    public var isMovable: Bool {
        switch self {
        case .item, .generator, .gift, .chest, .rainbow: return true
        case .fog, .pinata, .visitor, .bubble: return false
        }
    }
}

/// One extra reward a villager pays for an order, shown on the order card (Igor, Dec 20: "there will be
/// more than stars and coins, build it in now"). Stars and coins stay on the order itself.
public enum OrderReward: Codable, Hashable {
    case energy(Int)
    case gems(Int)
    case brushes(Int)
    case chest(ChestKind, Int)
    case gift(Int)
    case pack(PackKind)
    case rainbow
    /// Особый конверт: только из верхних наград ивентов, в нём карточка-сокровище (Album.treasures).
    case treasurePack
}

/// Заказ жителя. bigOfDay - большой заказ дня с подарком.
public struct Order: Codable, Hashable, Identifiable {
    public let id: Int
    public let villager: String
    public let needs: [Item]
    /// Цветной бонус: если все предметы этого цвета, награда ×2.
    public var bonusColor: PaintColor? = nil
    public let coins: Int
    public let stars: Int
    public let xp: Int
    public let bigOfDay: Bool
    /// Extra rewards on top of stars and coins (optional so old saves decode).
    public var extras: [OrderReward]? = nil
    /// Everything this order pays besides stars and coins, in the order the card shows it.
    public var rewards: [OrderReward] { extras ?? [] }

    public init(id: Int, villager: String, needs: [Item], coins: Int, stars: Int, xp: Int, bigOfDay: Bool = false) {
        self.id = id
        self.villager = villager
        self.needs = needs
        self.coins = coins
        self.stars = stars
        self.xp = xp
        self.bigOfDay = bigOfDay
    }
}

/// Что произошло за последний ход: интерфейс проигрывает это как анимации и звуки.
public enum GameEvent: Equatable {
    case spawned(cell: Int, item: Item)
    case giftDropped(cell: Int, tier: Int)
    case merged(cell: Int, result: Item)
    /// Пять одинаковых дали два предмета.
    case mergedFive(cells: [Int], result: Item)
    /// Счастливое слияние перепрыгнуло ступень.
    case lucky(cell: Int, result: Item)
    case generatorMerged(cell: Int, result: Generator)
    case giftMerged(cell: Int, tier: Int)
    case giftOpened(cell: Int, items: [Int])
    case discovered(Item)
    case fogThinned(cell: Int, layersLeft: Int)
    case fogCleared(cell: Int)
    case pinataHit(cell: Int, hitsLeft: Int)
    case pinataBurst(cell: Int, items: [Int])
    case pinataArrived(cell: Int)
    case visitorArrived(cell: Int)
    case visitorFed(cell: Int, gems: Int, gift: Int?)
    case visitorLeft(cell: Int)
    case comboChanged(Double)
    case frenzyStarted(until: Date)
    case marathonStarted
    case marathonStep(Int)
    case winterStarted
    case winterStep(Int)
    case bubbleAppeared(cell: Int, item: Item)
    case bubbleBought(cell: Int, item: Item)
    case bubblePopped(cell: Int)
    case orderDelivered(id: Int)
    /// Заказ сдан в цвете бонуса: награда ×2.
    case colorBonus(id: Int)
    case levelUp(Int)
    case objectRestored(location: String, object: String)
    case locationCompleted(String)
    /// «Золотая долина»: an object, a whole location, the whole valley is gilded; rewards are already paid.
    case objectGilded(location: String, object: String, rewards: [OrderReward])
    case locationGilded(String, rewards: [OrderReward])
    case valleyGilded(rewards: [OrderReward])
    case chainUnlocked(String)
    case chainCompleted(String)
    case chestMerged(cell: Int, kind: ChestKind, tier: Int)
    case chestOpened(cell: Int, kind: ChestKind, amount: Int)
    /// Гонка красок: пройдена ступень (номер с 0) и, если на ней сундук, какой.
    case raceStep(Int, chest: RaceChest?)
    case raceStarted(endsAt: Date)
    case wheelSpun(sector: Int, bet: Int)
    case diceRolled(Int, Int, bet: Int, cell: Int)
    case lapCompleted(Int)
    case paintDropped(path: [Bool], slot: Int, bet: Int)
    case playMilestone(Int, threshold: Int)
    case jackpot
    case recolored(cell: Int, color: PaintColor)
    case upgraded(cell: Int)
    case cut(cell: Int, other: Int)
    case questDone(Quest.Kind)
    case packReceived(PackKind)
    case packOpened(PackKind, [String])
    case setCompleted(Int)
    case albumCompleted
    case swapped(Int, Int)
    case moved(Int, Int)
}
