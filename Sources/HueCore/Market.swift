import Foundation

/// Валюта цены в лавке.
public enum Currency: String, Codable, Equatable {
    case coins, gems
}

/// Слот лавки: что продается, за что, куплен ли.
public struct MarketSlot: Codable, Equatable {
    public enum Goods: Codable, Equatable {
        case item(Item)
        case chest(ChestKind, Int)
        case gift(Int)
        case pack(PackKind)
        case brushes(Int)
        case energy(Int)
        case rainbow
    }
    public let goods: Goods
    public let price: Int
    public let currency: Currency
    public var sold = false
}

/// Все траты монет и кристаллов в игре, кроме покупок за деньги.
public enum Market {
    public static let slots = 6
    /// Лавка обновляется каждые 8 часов; раз в день обновить бесплатно, дальше за кристаллы.
    public static let refreshInterval: TimeInterval = 8 * 3600
    /// Платные обновления за день: 10, 20, 40, дальше 40.
    public static let refreshGems = [10, 20, 40]
    /// Энергия за монеты: 3 раза в день, каждый раз дороже.
    public static let coinEnergy = 50
    public static let coinEnergyPrices = [400, 800, 1600]
    /// Перекраска предмета: основной цвет за монеты, составной за кристаллы (зависит от ступени).
    public static func recolorPrice(_ item: Item, to color: PaintColor) -> (price: Int, currency: Currency) {
        PaintColor.primaries.contains(color)
            ? (100 * (item.tier + 1), .coins)
            : (3 * (item.tier + 1), .gems)
    }
    /// Ножницы: разрезать предмет на два ступенью ниже.
    public static func scissorsGems(_ item: Item) -> Int { 4 * item.tier }
    /// Кисть-ластик: снять слой тумана.
    public static let fogEraserCoins = 150
    /// Открыть коробку раньше её уровня (платный обход ожидания, «можно купить»).
    public static let boxSkipGems = 25
    /// Задержать гостя еще на 3 минуты.
    public static let visitorStayGems = 5
    /// Скины Плюм за кристаллы (эксклюзивы из гонок, альбомов и джекпота здесь не продаются).
    public static let skins: [String: Int] = ["chef": 300, "pirate": 450, "princess": 600, "astronaut": 800, "detective": 450]
    /// Декор деревни за монеты: 8 видов на каждую локацию, цена растет с локацией.
    public static let decorKinds = ["planter", "bench", "bunting", "plum_statue", "lamp", "birdhouse", "mosaic", "fountain"]
    public static func decorPrice(location: Int, kind: Int) -> Int { 300 * (location + 1) + 150 * kind }

    /// Generator workshop (coin sink, Igor Dec 21): each chain levels up 0…5 for coins.
    /// Per level: +4 % chance of an item one tier higher, +3 % chance the tap costs no energy.
    public static let genUpgradeCoins = [600, 1800, 4500, 9000, 16000]
    public static var genMaxLevel: Int { genUpgradeCoins.count }
    public static let genTierBonus = 0.04
    public static let genFreeChance = 0.03
    /// The first storage slots are bought with coins, the rest with gems.
    public static let storageCoinPrices = [800, 2000, 4000]
}

extension Game {
    // MARK: - Лавка

    func makeMarket() -> [MarketSlot] {
        var slots: [MarketSlot] = []
        let chains = state.unlockedChains
        // 3 предмета за монеты: ступени 2-4, иногда в цвете
        for _ in 0..<3 {
            let chain = chains.randomElement(using: &rng) ?? "paint"
            let tier = Int.random(in: 2...min(4, max(2, (state.bestTier[chain] ?? 2))), using: &rng)
            let item = Item(chain, tier, randomPrimary())
            slots.append(MarketSlot(goods: .item(item), price: item.value * 25, currency: .coins))
        }
        // сундук за монеты, конверт или кисти за кристаллы, подарок за кристаллы
        // no coin chest: 600 coins bought ~300 coins
        let kind = ChestKind.allCases.filter { $0 != .coins }.randomElement(using: &rng)!
        slots.append(MarketSlot(goods: .chest(kind, 1), price: kind == .gems ? 1200 : 600, currency: .coins))
        if random() < 0.5 {
            slots.append(MarketSlot(goods: .pack(.gold), price: 60, currency: .gems))
        } else {
            slots.append(MarketSlot(goods: .brushes(10), price: 40, currency: .gems))
        }
        if random() < 0.3 {
            slots.append(MarketSlot(goods: .rainbow, price: 50, currency: .gems))
        } else {
            slots.append(MarketSlot(goods: .gift(2), price: 35, currency: .gems))
        }
        return slots
    }

    /// Лавка обновляется сама каждые 8 часов.
    func refreshMarket() {
        let t = now()
        guard t >= (state.marketRefreshAt ?? .distantPast) else { return }
        state.market = makeMarket()
        state.marketRefreshAt = t.addingTimeInterval(Market.refreshInterval)
    }

    public var market: [MarketSlot] {
        refreshMarket()
        return state.market
    }

    func pay(_ price: Int, _ currency: Currency) -> Bool {
        switch currency {
        case .coins:
            guard state.coins >= price else { return false }
            state.coins -= price
        case .gems:
            guard state.gems >= price else { return false }
            state.gems -= price
        }
        return true
    }

    @discardableResult
    public func buyMarketSlot(_ index: Int) -> Bool {
        events = []
        refreshMarket()
        guard state.market.indices.contains(index), !state.market[index].sold else { return false }
        let slot = state.market[index]
        if case .item = slot.goods, emptyCount == 0 { return false }
        guard pay(slot.price, slot.currency) else { return false }
        state.market[index].sold = true
        switch slot.goods {
        case .item(let i): placeOrPend(.item(i)); discover(i)
        case .chest(let k, let t): placeOrPend(.chest(k, t))
        case .gift(let t): placeOrPend(.gift(t))
        case .pack(let p): givePack(p)
        case .brushes(let n): addBrushes(n, capped: false)
        case .energy(let n): addEnergy(n)
        case .rainbow: placeOrPend(.rainbow)
        }
        return true
    }

    /// Обновить лавку сейчас: раз в день бесплатно, дальше за кристаллы.
    @discardableResult
    public func refreshMarketNow() -> Bool {
        let today = now().utcDay
        if state.marketFreeRefreshDay != today {
            state.marketFreeRefreshDay = today
            state.marketPaidRefreshes = 0
        } else {
            guard pay(marketRefreshPrice ?? 0, .gems) else { return false }
            state.marketPaidRefreshes += 1
        }
        state.market = makeMarket()
        state.marketRefreshAt = now().addingTimeInterval(Market.refreshInterval)
        return true
    }

    /// Цена обновления лавки сейчас (nil - бесплатно).
    public var marketRefreshPrice: Int? {
        guard state.marketFreeRefreshDay == now().utcDay else { return nil }
        return Market.refreshGems[min(state.marketPaidRefreshes, Market.refreshGems.count - 1)]
    }

    // MARK: - Энергия за монеты

    public var coinEnergyPrice: Int? {
        let bought = state.coinEnergyDay == now().utcDay ? state.coinEnergyBought : 0
        return bought < Market.coinEnergyPrices.count ? Market.coinEnergyPrices[bought] : nil
    }

    @discardableResult
    public func buyEnergyForCoins() -> Bool {
        let today = now().utcDay
        if state.coinEnergyDay != today {
            state.coinEnergyDay = today
            state.coinEnergyBought = 0
        }
        guard let price = coinEnergyPrice, pay(price, .coins) else { return false }
        state.coinEnergyBought += 1
        addEnergy(Market.coinEnergy)
        return true
    }

    // MARK: - Инструменты

    /// Перекрасить предмет (наша фишка: собрать цвет бонуса заказа).
    @discardableResult
    public func recolor(at index: Int, to color: PaintColor) -> Bool {
        events = []
        guard colorsUnlocked, let item = piece(at: index)?.item, item.color != color else { return false }
        let p = Market.recolorPrice(item, to: color)
        guard pay(p.price, p.currency) else { return false }
        state.cells[index] = .item(Item(item.chain, item.tier, color))
        events.append(.recolored(cell: index, color: color))
        return true
    }

    /// Ножницы: предмет превращается в два ступенью ниже (нужна свободная клетка).
    @discardableResult
    public func cut(at index: Int) -> Bool {
        events = []
        guard let item = piece(at: index)?.item, item.tier >= 1, let free = nearestEmpty(to: index),
              pay(Market.scissorsGems(item), .gems) else { return false }
        let half = Item(item.chain, item.tier - 1, item.color)
        state.cells[index] = .item(half)
        state.cells[free] = .item(half)
        events.append(.cut(cell: index, other: free))
        return true
    }

    /// Кисть-ластик: снять слой тумана за монеты.
    @discardableResult
    public func eraseFog(at index: Int) -> Bool {
        events = []
        guard case .fog(let layers, let hidden)? = piece(at: index) else { return false }
        if boxLevel(index) != nil {
            guard pay(Market.boxSkipGems, .gems) else { return false }
            state.cells[index] = .fog(layers: 1, hidden: hidden)
            events.append(.fogThinned(cell: index, layersLeft: 1))
            return true
        }
        guard pay(Market.fogEraserCoins, .coins) else { return false }
        if layers <= 1 {
            state.cells[index] = hidden
            events.append(.fogCleared(cell: index))
        } else {
            state.cells[index] = .fog(layers: layers - 1, hidden: hidden)
            events.append(.fogThinned(cell: index, layersLeft: layers - 1))
        }
        return true
    }

    /// Задержать гостя еще на 3 минуты.
    @discardableResult
    public func keepVisitor(at index: Int) -> Bool {
        guard case .visitor(let v)? = piece(at: index), pay(Market.visitorStayGems, .gems) else { return false }
        state.cells[index] = .visitor(Visitor(kind: v.kind, wants: v.wants, leavesAt: v.leavesAt.addingTimeInterval(balance.visitorStay)))
        return true
    }

    // MARK: - Скины и декор

    @discardableResult
    public func buySkin(_ id: String) -> Bool {
        guard let price = Market.skins[id], !state.purchased.contains("skin_" + id), pay(price, .gems) else { return false }
        state.purchased.append("skin_" + id)
        return true
    }

    public func genLevel(_ chain: String) -> Int { min(Market.genMaxLevel, state.genLevels[chain] ?? 0) }

    /// Coins for the next workshop level of this chain, nil at max.
    public func genUpgradePrice(_ chain: String) -> Int? {
        let l = genLevel(chain)
        return l < Market.genMaxLevel ? Market.genUpgradeCoins[l] : nil
    }

    @discardableResult
    public func upgradeGenerator(_ chain: String) -> Bool {
        guard let price = genUpgradePrice(chain), pay(price, .coins) else { return false }
        state.genLevels[chain] = genLevel(chain) + 1
        return true
    }

    /// Декор локации за монеты (открывается вместе с локацией). Можно покупать несколько штук.
    @discardableResult
    public func buyDecor(location: Int, kind: Int) -> Bool {
        guard location <= state.locationIndex, Market.decorKinds.indices.contains(kind),
              catalog.locations.indices.contains(location),
              pay(Market.decorPrice(location: location, kind: kind), .coins) else { return false }
        let id = "\(catalog.locations[location].id)/\(Market.decorKinds[kind])"
        state.decor[id, default: 0] += 1
        return true
    }
}
