import Foundation

/// Особые карточки альбома (Igor, Dec 21): 6 карточек-сокровищ в месяц, которые нельзя вытянуть
/// из обычных конвертов и нельзя купить. Они приходят только в особом конверте, а он только из верхних
/// наград ивентов: алмазный сундук гонки, последняя ступень энергомарафона, 7-й день календаря,
/// последняя ступень тропинки подарков. Сокровища живут отдельным рядом и не нужны для 12 наборов,
/// поэтому экономика альбома не меняется: это бонусная цель с собственной наградой.
public enum TreasureRarity: String, Codable, CaseIterable {
    case sapphire, diamond
}

public extension Album {
    /// 4 сапфировые и 2 бриллиантовые карточки.
    static let treasures: [(id: String, rarity: TreasureRarity)] =
        (0..<4).map { ("t\($0)", .sapphire) } + (4..<6).map { ("t\($0)", .diamond) }
    /// Шанс бриллиантовой карточки в особом конверте.
    static let treasureDiamondChance = 0.18
    /// Гарантия: после стольких особых конвертов без бриллиантовой следующий даёт её.
    static let treasureDiamondPity = 4
    /// Обычные карточки в особом конверте, вдобавок к сокровищу.
    static let treasurePackExtra = 2
    /// Дубль сокровища превращается в звёзды дублей.
    static let treasureDupeStars: [TreasureRarity: Int] = [.sapphire: 15, .diamond: 40]
    /// Награда за все 6 сокровищ месяца.
    static let treasureReward = (energy: 600, gems: 120)
    /// Где взять особый конверт: ключи строк для «Как получить».
    static let treasureSources = ["treasure.src.race", "treasure.src.marathon", "treasure.src.calendar", "treasure.src.ladder"]
    static let treasurePackKey = "treasure"

    static func rarity(ofTreasure id: String) -> TreasureRarity? {
        treasures.first { $0.id == id }?.rarity
    }
}

extension Game {
    public var treasurePacks: Int { state.packs[Album.treasurePackKey] ?? 0 }
    public var treasureProgress: Int { Album.treasures.filter { cardCount($0.id) > 0 }.count }

    func giveTreasurePack(count: Int = 1) {
        refreshAlbum()
        state.packs[Album.treasurePackKey, default: 0] += count
        events.append(.packReceived(.diamond))
    }

    /// Открывает особый конверт: первым идёт сокровище (новое, если такое ещё есть), потом 2 обычные карточки.
    @discardableResult
    public func openTreasurePack() -> [CardDrop] {
        events = []
        refreshAlbum()
        guard treasurePacks > 0 else { return [] }
        state.packs[Album.treasurePackKey]! -= 1
        let diamond = state.treasureSinceDiamond + 1 >= Album.treasureDiamondPity || random() < Album.treasureDiamondChance
        let rarity: TreasureRarity = diamond ? .diamond : .sapphire
        let pool = Album.treasures.filter { $0.rarity == rarity }.map(\.id)
        let missing = pool.filter { cardCount($0) == 0 }
        let id = (missing.isEmpty ? pool : missing).randomElement(using: &rng)!
        let isNew = cardCount(id) == 0
        if !isNew { state.dupeStars += Album.treasureDupeStars[rarity] ?? 10 }
        state.cards[id, default: 0] += 1
        state.treasureSinceDiamond = rarity == .diamond ? 0 : state.treasureSinceDiamond + 1
        var drops = [CardDrop(id: id, stars: rarity == .diamond ? 7 : 6, isNew: isNew)]
        for _ in 0..<Album.treasurePackExtra {
            let c = randomCard(stars: rollStars())
            let s = Album.stars(of: c)
            let n = cardCount(c) == 0
            if !n { state.dupeStars += s }
            state.cards[c, default: 0] += 1
            drops.append(CardDrop(id: c, stars: s, isNew: n))
        }
        if drops.contains(where: { $0.isNew }) { state.packsSinceNew = 0 }
        events.append(.packOpened(.diamond, drops.map(\.id)))
        checkAlbumRewards()
        checkTreasureReward()
        return drops
    }

    func checkTreasureReward() {
        guard !state.treasureClaimed, treasureProgress == Album.treasures.count else { return }
        state.treasureClaimed = true
        addEnergy(Album.treasureReward.energy)
        state.gems += Album.treasureReward.gems
        placeOrPend(.rainbow)
        placeOrPend(.rainbow)
        let skin = "skin_treasure_\(state.albumMonth)"
        if !state.purchased.contains(skin) { state.purchased.append(skin) }
        events.append(.albumCompleted)
    }
}
