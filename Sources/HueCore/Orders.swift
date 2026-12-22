import Foundation

extension Game {
    /// Жители, которые сейчас могут заказывать: из открытых локаций.
    var activeVillagers: [String] {
        let upTo = min(state.locationIndex, catalog.locations.count - 1)
        var result: [String] = []
        for loc in catalog.locations[0...max(0, upTo)] {
            for v in loc.villagers where !result.contains(v) { result.append(v) }
        }
        return result
    }

    public func refillOrders() {
        let today = now().utcDay
        if state.level >= 3, state.bigOrderDay != today, !state.orders.contains(where: { $0.bigOfDay }) {
            state.bigOrderDay = today
            // first in the strip, so it is never the hidden 5th card
            state.orders.insert(makeOrder(big: true), at: 0)
        }
        // one card per villager: the square has 3 villagers, so 3 slots there
        while state.orders.count < min(balance.orderSlots, max(1, activeVillagers.count)) {
            state.orders.append(makeOrder(big: false))
        }
    }

    /// A second big order today for gems: offered once the day's own big order is delivered.
    /// Honest sink: the price buys an order card with its rewards shown, the player still has to fill it.
    public var extraBigOrderAvailable: Bool {
        let today = now().utcDay
        // forward only: a clock moved back never sells another one
        return state.level >= balance.extraBigOrderLevel && state.bigOrderDay == today && today > state.bigOrderExtraDay
            && !state.orders.contains(where: { $0.bigOfDay })
    }

    public var extraBigOrderPrice: Int { balance.extraBigOrderGems }

    @discardableResult
    public func buyExtraBigOrder() -> Bool {
        events = []
        tick()
        guard extraBigOrderAvailable, state.gems >= extraBigOrderPrice else { return false }
        state.gems -= extraBigOrderPrice
        state.bigOrderExtraDay = now().utcDay
        var order = makeOrder(big: true)
        // gems were just paid for it: the card gives everything a big order gives except gems
        order.extras = order.extras?.filter { if case .gems = $0 { return false }; return true }
        state.orders.insert(order, at: 0)
        return true
    }

    func makeOrder(big: Bool) -> Order {
        // a villager who is not already waiting, and never the same list twice on screen
        let busy = Set(state.orders.map(\.villager))
        let free = activeVillagers.filter { !busy.contains($0) }
        let villager = (free.isEmpty ? activeVillagers : free).randomElement(using: &rng) ?? "willow"
        let maxNeeds = big ? 3 : min(3, 1 + state.level / 3)
        var needs: [Item] = []
        // round 11 (bots: a 10-minutes-a-day player delivered 1.2 orders a day): one quick order is always
        // in the strip, a single piece two tiers under the best one made
        let quick = !big && state.level >= 4 && !state.orders.contains(where: isQuick)
        for _ in 0..<6 {
            needs = quick ? makeQuickNeeds() : makeNeeds(big: big, maxNeeds: maxNeeds)
            let key = needs.sorted { ($0.chain, $0.tier) < ($1.chain, $1.tier) }
            if !state.orders.contains(where: { $0.needs == key }) { break }
        }
        return finishOrder(villager: villager, needs: needs, big: big)
    }

    /// A quick order: one piece, at least two tiers under the best of its chain.
    public func isQuick(_ o: Order) -> Bool {
        !o.bigOfDay && o.needs.count == 1 && o.needs[0].tier <= max(1, (state.bestTier[o.needs[0].chain] ?? 0) - 2)
    }

    private func makeQuickNeeds() -> [Item] {
        let chain = state.unlockedChains.randomElement(using: &rng) ?? "paint"
        let best = state.bestTier[chain] ?? 0
        return [Item(chain, max(1, best - 2))]
    }

    private func makeNeeds(big: Bool, maxNeeds: Int) -> [Item] {
        let count = big ? 3 : Int.random(in: 1...max(1, maxNeeds), using: &rng)
        var needs: [Item] = []
        for _ in 0..<count {
            let chain = state.unlockedChains.randomElement(using: &rng) ?? "paint"
            let best = state.bestTier[chain] ?? 0
            let cap = (catalog.chain(chain)?.maxTier ?? 9) - 1
            // заказ чуть выше лучшего собранного: тянет вверх по цепочке, но остается достижимым
            // level 1: never tier 1, so the first order needs the player's own first merge
            let floor = state.level <= 1 ? 2 : 1
            let hi = min(cap, max(floor, best + (big ? 2 : 1)))
            let lo = min(hi, max(floor, hi - 2))
            needs.append(Item(chain, Int.random(in: lo...hi, using: &rng)))
        }
        return needs
    }

    private func finishOrder(villager: String, needs: [Item], big: Bool) -> Order {
        let value = needs.reduce(0) { $0 + $1.value }
        let mult = big ? 3 : 1
        var order = Order(id: state.nextOrderId,
                          villager: villager,
                          needs: needs.sorted { ($0.chain, $0.tier) < ($1.chain, $1.tier) },
                          coins: value * 4 * mult,
                          // bigger orders pay more stars per energy, not less
                          stars: max(1, (value + 5) / 6) * mult,
                          xp: (2 + value / 4) * mult,
                          bigOfDay: big)
        state.nextOrderId += 1
        order.extras = makeExtras(value: value, big: big)
        if colorsUnlocked, random() < 0.5 {
            // составные цвета чаще в дальних локациях: их надо смешивать
            let secondary = random() < min(0.7, 0.2 + 0.1 * Double(state.locationIndex))
            order.bonusColor = (secondary ? PaintColor.secondaries : PaintColor.primaries).randomElement(using: &rng)
        }
        return order
    }

    /// What an order pays besides stars and coins. Everything is shown on the card up front:
    /// no hidden rolls at delivery, the player sees why this order is worth doing first.
    func makeExtras(value: Int, big: Bool) -> [OrderReward] {
        var r: [OrderReward] = []
        if big {
            r.append(.gift(balance.bigOrderGiftTier))
            if state.level >= MiniGames.albumLevel { r.append(.pack(.silver)) }
            r.append(.gems(2))
        } else if state.ordersTotal + state.orders.count < 4 {
            // the first orders of the game are generous (Igor: hook the first 10 minutes)
            r.append(.chest(.energy, 0))
            r.append(.gems(5))
        } else {
            let roll = random()
            if roll < 0.15 { r.append(.energy(min(12, 3 + value / 4))) }
            // round 11 bots: an everyday player got 81 free gems a day, as much as the smallest pack holds
            else if roll < 0.20 { r.append(.gems(value >= 24 ? 2 : 1)) }
            else if roll < 0.25, state.level >= 3 { r.append(.chest(.energy, 0)) }
            else if roll < 0.33, state.level >= 4 { r.append(.chest(.coins, 0)) }
            else if roll < 0.35, state.level >= 6 { r.append(.rainbow) }
            if state.level >= MiniGames.albumLevel, random() < orderPackChance { r.append(.pack(.copper)) }
        }
        if Game.miniGamesLive && state.level >= MiniGames.minLevel, big || random() < balance.orderBrushChance {
            r.append(.brushes(big ? 3 : 1))
        }
        return r
    }

    func pay(_ reward: OrderReward, mult: Int) {
        switch reward {
        case .energy(let n): addEnergy(n * mult)
        case .gems(let n): state.gems += n * mult
        case .brushes(let n): addBrushes(n * mult)
        case .chest(let k, let t): placeOrPend(.chest(k, t))
        case .gift(let t): placeOrPend(.gift(t))
        case .pack(let p): givePack(p)
        case .rainbow: placeOrPend(.rainbow)
        case .treasurePack: giveTreasurePack()
        }
    }

    /// Подбор клеток под заказ: сначала предметы цвета бонуса, потом любые подходящие.
    /// Возвращает клетки и то, что осталось ненайденным.
    func match(_ order: Order) -> (cells: [Int], missing: [Item], bonus: Bool) {
        var used: Set<Int> = []
        var cells: [Int] = []
        var missing: [Item] = []
        var allColored = order.bonusColor != nil
        for need in order.needs {
            let fits = state.cells.indices.filter { i in
                guard !used.contains(i), let it = state.cells[i]?.item else { return false }
                return it.sameKind(need)
            }
            let colored = fits.first { state.cells[$0]?.item?.color == order.bonusColor }
            if let cell = (order.bonusColor != nil ? colored : nil) ?? fits.first {
                used.insert(cell)
                cells.append(cell)
                if state.cells[cell]?.item?.color != order.bonusColor { allColored = false }
            } else {
                missing.append(need)
                allColored = false
            }
        }
        return (cells, missing, allColored)
    }

    /// Клетки поля, которые закрывают заказ (по одной на каждую нужду, если есть).
    public func matchingCells(for order: Order) -> [Int] { match(order).cells }

    /// Чего не хватает для заказа. Пусто - можно отдавать.
    public func missing(for order: Order) -> [Item] { match(order).missing }

    /// Сдача сейчас даст цветной бонус ×2.
    public func bonusReady(_ order: Order) -> Bool {
        let m = match(order)
        return m.missing.isEmpty && m.bonus
    }

    public func canDeliver(_ order: Order) -> Bool { missing(for: order).isEmpty }

    /// «Почти готово»: заказы, где не хватает ровно одного предмета.
    public var almostDoneOrders: [Order] { state.orders.filter { missing(for: $0).count == 1 } }

    /// Отдает заказ: убирает предметы, начисляет монеты, звезды, опыт, кристаллы в копилку.
    @discardableResult
    public func deliver(orderId: Int) -> Bool {
        events = []
        tick()
        guard let idx = state.orders.firstIndex(where: { $0.id == orderId }) else { return false }
        let order = state.orders[idx]
        guard canDeliver(order) else { return false }
        let m = match(order)
        let mult = m.bonus ? 2 : 1
        for cell in m.cells { state.cells[cell] = nil }
        state.orders.remove(at: idx)
        state.coins += order.coins * mult * (100 + wardrobeBonus) / 100
        if goldenFinished {
            // nothing left to restore or gild: stars would be dead, pay them as coins
            state.coins += order.stars * mult * balance.finishedStarCoins
        } else {
            state.stars += order.stars * mult
        }
        state.passPoints += order.stars * mult
        if m.bonus { events.append(.colorBonus(id: order.id)) }
        state.ordersTotal += 1
        state.piggyGems = min(Shop.piggyMax, state.piggyGems + Shop.piggyPerOrder * (order.bigOfDay ? 3 : 1))
        if let extras = order.extras {
            // the card promised these: pay exactly what was shown (energy, gems and brushes count ×2 too)
            for r in extras { pay(r, mult: mult) }
        } else {
            // orders from older saves keep the old hidden rewards
            if order.bigOfDay { placeOrPend(.gift(balance.bigOrderGiftTier)); givePack(.silver) }
            else if random() < orderPackChance { givePack(.copper) }
            addBrushes(order.bigOfDay ? 3 : 1)
        }
        events.append(.orderDelivered(id: order.id))
        if isWinter { addWinterLights(Winter.orderLights * (order.bigOfDay ? 3 : 1) * (state.winterPass ? 2 : 1)) }
        addRacePoints(Game.racePoints(for: order) * (isGoldenHour ? 2 : 1) * mult)
        progressQuest(.order, 1)
        addXP(order.xp)
        refillOrders()
        return true
    }

    /// Chain of the weakest generator on the board (tier 0 first): the gift then merges with it at once.
    func spareGenerator() -> (String, Int)? {
        var best: (String, Int)?
        for case .generator(let g)? in state.cells where state.unlockedChains.contains(g.chain) {
            if g.tier + 1 < (catalog.chain(g.chain)?.generatorTiers ?? 5), best == nil || g.tier < best!.1 { best = (g.chain, g.tier) }
        }
        return best
    }

    func addXP(_ amount: Int) {
        state.xp += amount
        while state.xp >= balance.xpToNext(level: state.level) {
            state.xp -= balance.xpToNext(level: state.level)
            state.level += 1
            addEnergy(balance.levelUpEnergy)
            state.gems += balance.levelUpGems
            placeOrPend(.chest(.energy, state.level % 5 == 0 ? 1 : 0))
            if state.level % 2 == 0 { givePack(.copper) }
            // every 3rd level from 4: a second generator of a chain whose generator is still tier 0,
            // so generators can be merged into stronger ones
            if state.level >= 4 && state.level % 3 == 1, let spare = spareGenerator() {
                let chain = spare.0, tier = spare.1
                // same tier as the weakest one, so the two merge right away
                let center = (balance.rows - 1) * balance.cols + balance.cols / 2
                if tier == 0 || nearestEmpty(to: center) == nil {
                    state.pendingGenerators.append(chain)
                    placePendingGenerators()
                } else if let cell = nearestEmpty(to: center) {
                    state.cells[cell] = .generator(Generator(chain, tier))
                }
            }
            events.append(.levelUp(state.level))
            openBoxesByLevel()
        }
    }
}
