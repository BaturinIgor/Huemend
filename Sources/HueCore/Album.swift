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

/// Альбом месяца: 12 наборов по 9 карточек. Наборы становятся тяжелее: в первых нет золотых,
/// в последнем 4 золотые (5★). Награды растут вместе со сложностью.
/// Golden cards drop from gold/diamond packs (with a pity) and a joker can take them. Jokers survive the month.
public enum Album {
    public static let sets = 12
    public static let cardsPerSet = 9
    /// Звездность карточек каждого набора (по 9 штук).
    /// One golden card per set from set 4 on, two in the last set (10 golds in all).
    public static let starsBySet: [[Int]] = [
        [1, 1, 1, 1, 2, 2, 2, 3, 3],
        [1, 1, 1, 2, 2, 2, 3, 3, 4],
        [1, 1, 1, 2, 2, 3, 3, 4, 4],
        [1, 1, 2, 2, 2, 3, 3, 4, 5],
        [1, 1, 2, 2, 3, 3, 4, 4, 5],
        [1, 2, 2, 2, 3, 3, 4, 4, 5],
        [1, 1, 2, 3, 3, 4, 4, 4, 5],
        [1, 2, 2, 3, 3, 4, 4, 4, 5],
        [2, 2, 3, 3, 4, 4, 4, 4, 5],
        [2, 2, 3, 3, 4, 4, 4, 4, 5],
        [2, 3, 3, 4, 4, 4, 4, 4, 5],
        [3, 3, 4, 4, 4, 4, 4, 5, 5]
    ]
    /// A gold pack guarantees a golden card after this many gold/diamond packs without one; a diamond pack after 2.
    public static func goldPity(_ kind: PackKind) -> Int? {
        switch kind {
        case .gold: return 5
        case .diamond: return 2
        default: return nil
        }
    }
    /// Веса выпадения по звездам 1...5 (для обычных слотов, 5★ только в гарантированном).
    public static let weights: [Double] = [50, 28, 14, 7, 0]
    /// Через сколько конвертов без новой карточки следующий гарантированно приносит новую.
    public static let pity = 8
    /// Цены конвертов в звездах дублей.
    public static let dupeShop: [PackKind: Int] = [.silver: 40, .gold: 120, .diamond: 350]
    public static let finalDays = 3

    public static func cardId(set: Int, card: Int) -> String { "s\(set)c\(card)" }
    public static func stars(set: Int, card: Int) -> Int { starsBySet[set][card] }
    public static let allCards: [(id: String, set: Int, stars: Int)] =
        (0..<sets).flatMap { s in (0..<cardsPerSet).map { c in (cardId(set: s, card: c), s, starsBySet[s][c]) } }

    public static func stars(of id: String) -> Int {
        allCards.first { $0.id == id }?.stars ?? 1
    }

    /// Награда набора: чем тяжелее набор, тем она больше.
    public static func setReward(_ set: Int) -> (energy: Int, gems: Int, chest: Piece, pack: PackKind?) {
        let energy = [40, 50, 60, 80, 100, 120, 150, 180, 220, 260, 320, 400][set]
        let gems = [5, 6, 8, 10, 12, 15, 20, 25, 30, 40, 50, 60][set]
        let chest: Piece = set < 4 ? .chest(.energy, 0) : (set < 8 ? .chest(.energy, 1) : .chest(.gems, 1))
        let pack: PackKind? = set < 3 ? nil : (set < 6 ? .silver : (set < 9 ? .gold : .diamond))
        return (energy, gems, chest, pack)
    }

    /// Обмен звезд дублей на энергию.
    public static let dupeEnergy: [(stars: Int, energy: Int)] = [(20, 25), (60, 80), (150, 220)]

    public static let albumEnergy = 1500
    public static let albumGems = 200

    /// Номер месяца UTC (год * 12 + месяц) и дней до конца месяца.
    public static func month(_ date: Date) -> (index: Int, daysLeft: Int) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let c = cal.dateComponents([.year, .month, .day], from: date)
        let days = cal.range(of: .day, in: .month, for: date)?.count ?? 30
        return ((c.year ?? 0) * 12 + (c.month ?? 1) - 1, days - (c.day ?? 1))
    }

    /// A first album started with fewer days left than this lasts through the next month too.
    public static let graceDays = 10

    static func daysInMonth(index: Int) -> Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        guard let d = cal.date(from: DateComponents(year: index / 12, month: index % 12 + 1, day: 1)) else { return 30 }
        return cal.range(of: .day, in: .month, for: d)?.count ?? 30
    }
}

extension Game {
    public var albumMonth: Int { calendarNow.album.index }
    /// Финальный рывок: последние 3 дня месяца карточек падает вдвое больше.
    public var isAlbumFinal: Bool { albumDaysLeft < Album.finalDays }
    /// Days left in the player's album. A first album started in the last days of a month runs through
    /// the next month too (r10: a Dec 24 install lost its album after 6 days).
    public var albumDaysLeft: Int {
        let cal = calendarNow.album
        guard state.albumMonth > cal.index else { return cal.daysLeft }
        return cal.daysLeft + Album.daysInMonth(index: state.albumMonth)
    }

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
            return missing.count == 1
        }
    }

    /// Новый месяц: звезды дублей становятся энергией, альбом начинается заново.
    func refreshAlbum() {
        let m = albumMonth
        // forward only: a clock moved back never wipes the album
        guard state.albumMonth < m else { return }
        let first = state.albumMonth == -1
        if !first, state.dupeStars > 0 {
            addEnergy(min(300, state.dupeStars))
        }
        // a first album started in the last days of a month runs through the next month too
        state.albumMonth = first && calendarNow.album.daysLeft < Album.graceDays ? m + 1 : m
        state.cards = [:]
        state.dupeStars = 0
        state.setsClaimed = []
        state.albumClaimed = false
        state.treasureClaimed = false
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
                let pityGold = Album.goldPity(kind).map { state.packsSinceGold + 1 >= $0 } ?? false
                let stars = (pityGold || random() < kind.goldChance) ? 5 : Int.random(in: minStars...4, using: &rng)
                id = randomCard(stars: stars)
            } else {
                id = randomCard(stars: rollStars())
            }
            let stars = Album.stars(of: id)
            let isNew = cardCount(id) == 0
            if isNew { anyNew = true } else { state.dupeStars += stars }
            state.cards[id, default: 0] += 1
            drops.append(CardDrop(id: id, stars: stars, isNew: isNew))
        }
        state.packsSinceNew = anyNew ? 0 : state.packsSinceNew + 1
        if kind >= .gold {
            state.packsSinceGold = drops.contains { $0.stars == 5 } ? 0 : state.packsSinceGold + 1
        }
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

    /// Golden cards come from the missing ones first, so a lucky gold is never wasted.
    func randomCard(stars: Int) -> String {
        if stars == 5, let miss = missingCards(maxStars: 5).filter({ Album.stars(of: $0) == 5 }).randomElement(using: &rng) {
            return miss
        }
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
            if let p = r.pack { givePack(p) }
            if s >= 9 { placeOrPend(.rainbow) }
            events.append(.setCompleted(s))
        }
        if !state.albumClaimed, state.setsClaimed.count == Album.sets {
            state.albumClaimed = true
            addEnergy(Album.albumEnergy)
            state.gems += Album.albumGems
            let skin = "skin_album_\(state.albumMonth)"
            if !state.purchased.contains(skin) { state.purchased.append(skin); state.equippedSkin = "album" }
            events.append(.albumCompleted)
        }
    }

    /// Joker: any missing card, golden ones too (players pay for it).
    @discardableResult
    public func useJoker(card id: String) -> Bool {
        events = []
        refreshAlbum()
        guard state.jokers > 0, cardCount(id) == 0,
              Album.allCards.contains(where: { $0.id == id }) else { return false }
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

    /// Энергия за звезды дублей.
    @discardableResult
    public func exchangeDupesForEnergy(_ option: Int) -> Bool {
        refreshAlbum()
        guard Album.dupeEnergy.indices.contains(option) else { return false }
        let o = Album.dupeEnergy[option]
        guard state.dupeStars >= o.stars else { return false }
        state.dupeStars -= o.stars
        addEnergy(o.energy)
        return true
    }

    /// Шанс конверта за обычный заказ: в финальный рывок вдвое выше.
    var orderPackChance: Double { isAlbumFinal ? 0.3 : 0.15 }
}
