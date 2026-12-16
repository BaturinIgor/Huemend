import Foundation

/// Конверт с карточками альбома месяца.
public enum PackKind: String, Codable, CaseIterable, Comparable {
    case copper, silver, gold, diamond

    public static func < (a: PackKind, b: PackKind) -> Bool {
        allCases.firstIndex(of: a)! < allCases.firstIndex(of: b)!
    }

    /// Сколько карточек в конверте.
    public var size: Int {
        switch self {
        case .copper: return 2
        case .silver: return 3
        case .gold: return 4
        case .diamond: return 6
        }
    }

    /// Минимальная звездность гарантированной карточки (nil - без гарантии).
    public var guaranteedStars: Int? {
        switch self {
        case .copper: return nil
        case .silver: return 3
        case .gold, .diamond: return 4
        }
    }

    /// Шанс, что гарантированная карточка будет золотой (5★).
    public var goldChance: Double {
        switch self {
        case .copper, .silver: return 0
        case .gold: return 0.06
        case .diamond: return 0.35
        }
    }
}

/// Карточка из конверта: какая и новая ли.
public struct CardDrop: Equatable {
    public let id: String
    public let stars: Int
    public let isNew: Bool
}

/// Альбом месяца: 12 наборов по 9 карточек. Звездность карточек в наборе: 1,1,1,2,2,3,3,4,5.
/// Золотые (5★) выпадают только из золотых и алмазных конвертов, джокер их не берет.
public enum Album {
    public static let sets = 12
    public static let cardsPerSet = 9
    public static let starsByIndex = [1, 1, 1, 2, 2, 3, 3, 4, 5]
    /// Веса выпадения по звездам 1...5 (для обычных слотов, 5★ только в гарантированном).
    public static let weights: [Double] = [50, 28, 14, 7, 0]
    /// Через сколько конвертов без новой карточки следующий гарантированно приносит новую.
    public static let pity = 8
    /// Цены конвертов в звездах дублей.
    public static let dupeShop: [PackKind: Int] = [.silver: 40, .gold: 120, .diamond: 350]
    public static let finalDays = 3

    public static func cardId(set: Int, card: Int) -> String { "s\(set)c\(card)" }
    public static func stars(card: Int) -> Int { starsByIndex[card] }
    public static var allCards: [(id: String, set: Int, stars: Int)] {
        (0..<sets).flatMap { s in (0..<cardsPerSet).map { c in (cardId(set: s, card: c), s, stars(card: c)) } }
    }

    public static func setReward(_ set: Int) -> (energy: Int, gems: Int, chest: Piece) {
        (energy: 100 + set * 30, gems: 10 + set * 2, chest: .chest(set >= 8 ? .gems : .energy, min(2, set / 4)))
    }

    public static let albumEnergy = 2500
    public static let albumGems = 300

    /// Номер месяца UTC (год * 12 + месяц) и дней до конца месяца.
    public static func month(_ date: Date) -> (index: Int, daysLeft: Int) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let c = cal.dateComponents([.year, .month, .day], from: date)
        let days = cal.range(of: .day, in: .month, for: date)?.count ?? 30
        return ((c.year ?? 0) * 12 + (c.month ?? 1) - 1, days - (c.day ?? 1))
    }
}

extension Game {
    public var albumMonth: Int { Album.month(now()).index }
    /// Финальный рывок: последние 3 дня месяца карточек падает вдвое больше.
    public var isAlbumFinal: Bool { Album.month(now()).daysLeft < Album.finalDays }

    public func cardCount(_ id: String) -> Int { state.cards[id] ?? 0 }

    public func setProgress(_ set: Int) -> Int {
        (0..<Album.cardsPerSet).filter { cardCount(Album.cardId(set: set, card: $0)) > 0 }.count
    }

    public var albumProgress: Double {
        let have = Album.allCards.filter { cardCount($0.id) > 0 }.count
        return Double(have) / Double(Album.sets * Album.cardsPerSet)
    }

    /// Наборы, где не хватает ровно одной карточки, и она не золотая: джокер закроет набор.
    public var setsOneAway: [Int] {
        (0..<Album.sets).filter { s in
            let missing = (0..<Album.cardsPerSet).filter { cardCount(Album.cardId(set: s, card: $0)) == 0 }
            return missing.count == 1 && Album.stars(card: missing[0]) < 5
        }
    }

    /// Новый месяц: звезды дублей становятся энергией, альбом начинается заново.
    func refreshAlbum() {
        let m = albumMonth
        guard state.albumMonth != m else { return }
        if state.albumMonth != -1, state.dupeStars > 0 {
            addEnergy(min(500, state.dupeStars))
        }
        state.albumMonth = m
        state.cards = [:]
        state.dupeStars = 0
        state.jokers = 0
        state.setsClaimed = []
        state.albumClaimed = false
        state.packsSinceNew = 0
    }

    /// Выдать конверт в запас (открывается тапом в альбоме).
    func givePack(_ kind: PackKind, count: Int = 1) {
        refreshAlbum()
        state.packs[kind.rawValue, default: 0] += count
        events.append(.packReceived(kind))
    }

    /// Открывает конверт из запаса. Возвращает выпавшие карточки (пусто - конверта нет).
    @discardableResult
    public func openPack(_ kind: PackKind) -> [CardDrop] {
        events = []
        refreshAlbum()
        guard (state.packs[kind.rawValue] ?? 0) > 0 else { return [] }
        state.packs[kind.rawValue]! -= 1
        var drops: [CardDrop] = []
        var anyNew = false
        for slot in 0..<kind.size {
            let id: String
            if slot == 0, state.packsSinceNew + 1 >= Album.pity, let forced = missingCards(maxStars: 4).randomElement(using: &rng) {
                id = forced
            } else if slot == 0, let minStars = kind.guaranteedStars {
                let stars = random() < kind.goldChance ? 5 : Int.random(in: minStars...4, using: &rng)
                id = randomCard(stars: stars)
            } else {
                id = randomCard(stars: rollStars())
            }
            let stars = Album.stars(card: Int(id.split(separator: "c").last!)!)
            let isNew = cardCount(id) == 0
            if isNew { anyNew = true } else { state.dupeStars += stars }
            state.cards[id, default: 0] += 1
            drops.append(CardDrop(id: id, stars: stars, isNew: isNew))
        }
        state.packsSinceNew = anyNew ? 0 : state.packsSinceNew + 1
        events.append(.packOpened(kind, drops.map(\.id)))
        checkAlbumRewards()
        progressQuest(.chest, 1)
        return drops
    }

    func rollStars() -> Int {
        let total = Album.weights.reduce(0, +)
        var x = random() * total
        for (i, w) in Album.weights.enumerated() {
            if x < w { return i + 1 }
            x -= w
        }
        return 1
    }

    func randomCard(stars: Int) -> String {
        let pool = Album.allCards.filter { $0.stars == stars }
        return pool.randomElement(using: &rng)!.id
    }

    func missingCards(maxStars: Int) -> [String] {
        Album.allCards.filter { $0.stars <= maxStars && cardCount($0.id) == 0 }.map(\.id)
    }

    func checkAlbumRewards() {
        for s in 0..<Album.sets where !state.setsClaimed.contains(s) && setProgress(s) == Album.cardsPerSet {
            state.setsClaimed.append(s)
            let r = Album.setReward(s)
            addEnergy(r.energy)
            state.gems += r.gems
            placeOrPend(r.chest)
            events.append(.setCompleted(s))
        }
        if !state.albumClaimed, state.setsClaimed.count == Album.sets {
            state.albumClaimed = true
            addEnergy(Album.albumEnergy)
            state.gems += Album.albumGems
            let skin = "skin_album_\(state.albumMonth)"
            if !state.purchased.contains(skin) { state.purchased.append(skin) }
            events.append(.albumCompleted)
        }
    }

    /// Джокер: любая недостающая не золотая карточка.
    @discardableResult
    public func useJoker(card id: String) -> Bool {
        events = []
        refreshAlbum()
        guard state.jokers > 0, cardCount(id) == 0,
              let card = Album.allCards.first(where: { $0.id == id }), card.stars < 5 else { return false }
        state.jokers -= 1
        state.cards[id] = 1
        state.packsSinceNew = 0
        checkAlbumRewards()
        return true
    }

    /// Конверт за звезды дублей.
    @discardableResult
    public func buyPackWithDupes(_ kind: PackKind) -> Bool {
        refreshAlbum()
        guard let price = Album.dupeShop[kind], state.dupeStars >= price else { return false }
        state.dupeStars -= price
        givePack(kind)
        return true
    }

    /// Шанс конверта за обычный заказ: в финальный рывок вдвое выше.
    var orderPackChance: Double { isAlbumFinal ? 0.3 : 0.15 }
}
