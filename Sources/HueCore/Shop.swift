import Foundation

/// Что дает покупка. Цены в рублях/долларах живут в App Store Connect, здесь только содержимое.
public struct ProductDef: Equatable {
    public let id: String
    public var gems = 0
    public var energy = 0
    /// Звезды для починки объектов (наборы «глава почти»).
    public var stars = 0
    public var giftTier: Int?
    public var luckyBoost: TimeInterval = 0
    public var frenzy = false
    public var vipDays = 0
    public var skin: String?
    public var oneTime = false
    /// Пакет кристаллов: на первую покупку вдвое больше.
    public var isGemPack = false
    public var brushes = 0
    public var packs: [PackKind] = []
    public var jokers = 0
}

/// Пункт награды пропуска.
public enum PassReward: Equatable {
    case coins(Int)
    case energy(Int)
    case gems(Int)
    case gift(Int)
    case skin(String)
    case rainbow
}

/// Оффер, который стоит показать прямо сейчас, и почему.
public struct Offer: Equatable {
    public enum Reason: String, Equatable {
        /// Стартовый набор: после первой нехватки энергии или с 3 уровня, 48 часов.
        case starter
        /// Энергия кончилась, а заказу не хватает одного предмета.
        case rescue
        /// Копилка полная: разбить выгодно.
        case piggyFull
        /// В пропуске уже накопились премиум-награды: купишь - заберешь все сразу.
        case passWaiting
        /// Шкала комбо почти полная: раж прямо сейчас за кристаллы.
        case frenzyTease
        /// Гонка кончается через 12 часов, до следующего сундука осталось меньше 20%.
        case raceAlmost
        /// В наборе не хватает одной карточки: джокер закроет набор.
        case albumOneAway
        /// Последние дни месяца, альбом почти собран: алмазный конверт.
        case albumFinal
        /// В главе осталось 1-2 непочиненных объекта, а звезд не хватает: досмотри финал сейчас.
        case chapterAlmost
        /// До нового уровня меньше 10% опыта, а энергия на нуле.
        case levelAlmost
    }
    public let reason: Reason
    public let productId: String?
    public let expiresAt: Date?
}

public enum Shop {
    public static let piggyPerOrder = 6
    public static let piggyMax = 600
    public static let piggyMin = 300
    public static let passTiers = 30
    public static let passPointsPerTier = 10
    /// round 11: 20/50/120 gems made free gems worth 1000+ energy a day for an active player
    /// The most stars a chapter push adds; the offer shows only when the gap is within it.
    public static let chapterPushCap = 400
    public static let energyForGems = [(gems: 30, energy: 100), (gems: 80, energy: 300), (gems: 200, energy: 800)]
    public static let frenzyGems = 15
    public static let starterWindow: TimeInterval = 48 * 3600

    // r12 (paying buyer 6.0): small offers also pay stars, the one thing a payer with spare energy still lacks
    public static let products: [ProductDef] = [
        ProductDef(id: "starter", gems: 400, energy: 500, giftTier: 3, luckyBoost: 3600, skin: "chef", oneTime: true),
        ProductDef(id: "rescue", gems: 60, energy: 300, stars: 30, frenzy: true),
        ProductDef(id: "piggy"),
        ProductDef(id: "pass", oneTime: false),
        ProductDef(id: "race_push", gems: 70, energy: 500, stars: 40),
        ProductDef(id: "brushes_s", brushes: 30),
        ProductDef(id: "brushes_l", gems: 50, brushes: 120),
        ProductDef(id: "pack_gold", packs: [.gold]),
        ProductDef(id: "pack_diamond", packs: [.diamond]),
        ProductDef(id: "joker", packs: [.silver], jokers: 1),
        ProductDef(id: "album_bundle", gems: 100, packs: [.diamond, .diamond, .gold], jokers: 2),
        ProductDef(id: "chapter_push", gems: 60, energy: 300, stars: 40),
        ProductDef(id: "level_push", gems: 40, energy: 300, stars: 40),
        ProductDef(id: "lucky", gems: 40, luckyBoost: 2 * 3600),
        ProductDef(id: "vip_week", vipDays: 7),
        ProductDef(id: "ladder_1"),
        ProductDef(id: "ladder_2"),
        ProductDef(id: "ladder_3"),
        ProductDef(id: "one_plus"),
        ProductDef(id: "winter_pass"),
        ProductDef(id: "gems_1", gems: 80, isGemPack: true),
        ProductDef(id: "gems_2", gems: 550, isGemPack: true),
        ProductDef(id: "gems_3", gems: 1200, isGemPack: true),
        ProductDef(id: "gems_4", gems: 2600, isGemPack: true),
        ProductDef(id: "gems_5", gems: 7000, isGemPack: true),
        ProductDef(id: "gems_6", gems: 15500, isGemPack: true)
    ]

    public static func product(_ id: String) -> ProductDef? { products.first { $0.id == id } }

    /// Награды пропуска: бесплатная дорожка и премиум. Каждая 5-я ступень - подарок, последняя - скин.
    public static func passReward(tier: Int, premium: Bool) -> PassReward {
        if premium {
            if tier == passTiers - 1 { return .skin("royal") }
            if tier % 5 == 4 { return .gift(min(3, 1 + tier / 10)) }
            if tier % 5 == 2 { return .rainbow }
            return .gems(10 + tier)
        }
        if tier % 5 == 4 { return .gift(min(2, tier / 10)) }
        return tier % 2 == 0 ? .coins(50 + tier * 10) : .energy(20 + tier)
    }
}

extension Game {
    // MARK: - Покупки (вызывает StoreKit после проверки транзакции)

    /// Выдает покупку. Повторная выдача той же транзакции ничего не делает.
    @discardableResult
    public func grantPurchase(_ productId: String, transactionId: String) -> Bool {
        events = []
        guard let p = Shop.product(productId), !state.grantedTransactions.contains(transactionId) else { return false }
        if p.oneTime, state.purchased.contains(productId) {
            // bought twice (e.g. a second device): never keep the money for nothing, pay its gems instead
            state.grantedTransactions.append(transactionId)
            state.gems += max(p.gems, 150)
            return true
        }
        state.grantedTransactions.append(transactionId)
        if !state.purchased.contains(productId) { state.purchased.append(productId) }
        var gems = p.gems
        if p.isGemPack, !state.firstPurchaseDone {
            gems *= 2
            state.firstPurchaseDone = true
        }
        let bonus = bumpBuyChain()
        state.gems += gems + gems * bonus / 100
        grantSpecial(productId, bonus: bonus)
        if p.energy > 0 { addEnergy(p.energy) }
        // round 11: the chapter push finishes the next object (it used to give 40 stars toward objects of 136–837)
        if productId == "chapter_push", let loc = currentLocation,
           let cheapest = loc.objects.filter({ !isRestored(location: loc.id, object: $0.id) }).map(\.stars).min() {
            state.stars += max(p.stars, min(Shop.chapterPushCap, cheapest - state.stars))
        } else {
            state.stars += p.stars
        }
        if let tier = p.giftTier { placeOrPend(.gift(tier)) }
        if p.luckyBoost > 0 {
            let from = max(now(), state.luckyBoostUntil ?? .distantPast)
            state.luckyBoostUntil = from.addingTimeInterval(p.luckyBoost)
        }
        if p.vipDays > 0 {
            let from = max(now(), state.vipUntil ?? .distantPast)
            state.vipUntil = from.addingTimeInterval(Double(p.vipDays) * 86400)
        }
        if let skin = p.skin {
            if !state.purchased.contains("skin_" + skin) { state.purchased.append("skin_" + skin) }
            state.equippedSkin = skin
        }
        if p.frenzy { startFrenzy() }
        if p.brushes > 0 { addBrushes(p.brushes, capped: false) }
        for k in p.packs { givePack(k) }
        if p.jokers > 0 {
            refreshAlbum()
            state.jokers += p.jokers
        }
        if productId == "piggy" {
            state.gems += state.piggyGems
            state.piggyGems = 0
        }
        if productId == "pass" { state.passPremium = true }
        return true
    }

    // MARK: - Траты кристаллов

    /// Энергия за кристаллы: чем больше пачка, тем выгоднее.
    @discardableResult
    public func buyEnergy(pack: Int) -> Bool {
        guard Shop.energyForGems.indices.contains(pack) else { return false }
        let p = Shop.energyForGems[pack]
        guard state.gems >= p.gems else { return false }
        state.gems -= p.gems
        addEnergy(p.energy)
        return true
    }

    /// Радужный раж прямо сейчас за кристаллы.
    @discardableResult
    public func buyFrenzy() -> Bool {
        events = []
        guard !isFrenzy, state.gems >= Shop.frenzyGems else { return false }
        state.gems -= Shop.frenzyGems
        startFrenzy()
        return true
    }

    // MARK: - Пропуск

    public var passTier: Int { min(Shop.passTiers, state.passPoints / Shop.passPointsPerTier) }

    /// Сколько премиум-наград уже можно было бы забрать: главный аргумент купить пропуск.
    public var passPremiumWaiting: Int {
        guard !state.passPremium else { return 0 }
        return (0..<passTier).filter { !state.passClaimedPremium.contains($0) }.count
    }

    @discardableResult
    public func claimPass(tier: Int, premium: Bool) -> PassReward? {
        events = []
        guard tier >= 0, tier < passTier else { return nil }
        if premium {
            guard state.passPremium, !state.passClaimedPremium.contains(tier) else { return nil }
            state.passClaimedPremium.append(tier)
        } else {
            guard !state.passClaimedFree.contains(tier) else { return nil }
            state.passClaimedFree.append(tier)
        }
        let reward = Shop.passReward(tier: tier, premium: premium)
        switch reward {
        case .coins(let n): state.coins += n
        case .energy(let n): addEnergy(n)
        case .gems(let n): state.gems += n
        case .gift(let t): placeOrPend(.gift(t))
        case .rainbow: placeOrPend(.rainbow)
        case .skin(let s): if !state.purchased.contains("skin_" + s) { state.purchased.append("skin_" + s) }
        }
        return reward
    }

    // MARK: - Офферы

    /// Офферы, которые стоит показать сейчас, по важности. Интерфейс показывает первый
    /// и вызывает markOfferShown, чтобы не надоедать.
    public func offers() -> [Offer] {
        refreshEnergy()
        let t = now()
        var result: [Offer] = []
        func cooled(_ r: Offer.Reason, _ cooldown: TimeInterval) -> Bool {
            guard let shown = state.offerShownAt[r.rawValue] else { return true }
            return t.timeIntervalSince(shown) >= cooldown
        }
        if state.energy < 1, !almostDoneOrders.isEmpty, cooled(.rescue, 12 * 3600) {
            result.append(Offer(reason: .rescue, productId: "rescue", expiresAt: nil))
        }
        if !state.purchased.contains("starter"), state.locationIndex >= 1 || state.energy < 1 {
            let first = state.offerShownAt["starter_first"] ?? t
            let ends = first.addingTimeInterval(Shop.starterWindow)
            if ends > t, cooled(.starter, 12 * 3600) {
                result.append(Offer(reason: .starter, productId: "starter", expiresAt: ends))
            }
        }
        if state.combo >= 0.75, !isFrenzy, state.gems >= Shop.frenzyGems, cooled(.frenzyTease, 10 * 60) {
            result.append(Offer(reason: .frenzyTease, productId: nil, expiresAt: nil))
        }
        if let r = state.race, r.endsAt.timeIntervalSince(t) <= 12 * 3600, let next = raceNextChest,
           next.progress >= 0.8, cooled(.raceAlmost, 4 * 3600) {
            result.append(Offer(reason: .raceAlmost, productId: "race_push", expiresAt: r.endsAt))
        }
        if !setsOneAway.isEmpty, state.jokers == 0, cooled(.albumOneAway, 48 * 3600) {
            result.append(Offer(reason: .albumOneAway, productId: "joker", expiresAt: nil))
        }
        if isAlbumFinal, albumProgress >= 0.85, !state.albumClaimed, cooled(.albumFinal, 12 * 3600) {
            result.append(Offer(reason: .albumFinal, productId: "pack_diamond", expiresAt: nil))
        }
        if let loc = currentLocation {
            let left = loc.objects.filter { !isRestored(location: loc.id, object: $0.id) }
            if (1...2).contains(left.count), let cheapest = left.map(\.stars).min(),
               state.stars < cheapest, cheapest - state.stars <= Shop.chapterPushCap, cooled(.chapterAlmost, 24 * 3600) {
                result.append(Offer(reason: .chapterAlmost, productId: "chapter_push", expiresAt: nil))
            }
        }
        let need = balance.xpToNext(level: state.level)
        if state.energy < 1, need > 0, need - state.xp <= max(1, need / 10), cooled(.levelAlmost, 3 * 3600) {
            result.append(Offer(reason: .levelAlmost, productId: "level_push", expiresAt: nil))
        }
        if state.piggyGems >= Shop.piggyMax, cooled(.piggyFull, 72 * 3600) {
            result.append(Offer(reason: .piggyFull, productId: "piggy", expiresAt: nil))
        }
        if passPremiumWaiting >= 3, cooled(.passWaiting, 24 * 3600) {
            result.append(Offer(reason: .passWaiting, productId: "pass", expiresAt: nil))
        }
        // r5 (business, psychologist): no paid pop-up before the chapter-1 finale. The first
        // energy-out is met by the free/ad refill, not by two price tags.
        if state.locationIndex < 1 { result.removeAll { $0.productId != nil } }
        return result
    }

    public func markOfferShown(_ reason: Offer.Reason) {
        let t = now()
        state.offerShownAt[reason.rawValue] = t
        if reason == .starter, state.offerShownAt["starter_first"] == nil {
            state.offerShownAt["starter_first"] = t
        }
    }

    /// Копилку можно разбить, когда в ней набралось достаточно.
    public var canBreakPiggy: Bool { state.piggyGems >= Shop.piggyMin }
}

/// Rewarded video for energy: 25 a view, at most `adEnergyDaily` views a day.
public enum AdEnergy {
    public static let amount = 25
    public static let daily = 5
}

public extension Game {
    var adEnergyLeft: Int {
        let day = Int(now().timeIntervalSince1970 / 86400)
        if day < state.adEnergyDay { return 0 }
        return state.adEnergyDay == day ? max(0, AdEnergy.daily - state.adEnergyToday) : AdEnergy.daily
    }
    @discardableResult
    func claimAdEnergy() -> Bool {
        let day = Int(now().timeIntervalSince1970 / 86400)
        if day > state.adEnergyDay { state.adEnergyDay = day; state.adEnergyToday = 0 }
        guard state.adEnergyToday < AdEnergy.daily else { return false }
        state.adEnergyToday += 1
        addEnergy(AdEnergy.amount)
        return true
    }
}
