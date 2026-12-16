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
            state.orders.append(makeOrder(big: true))
        }
        while state.orders.count < balance.orderSlots {
            state.orders.append(makeOrder(big: false))
        }
    }

    func makeOrder(big: Bool) -> Order {
        let villager = activeVillagers.randomElement(using: &rng) ?? "willow"
        let maxNeeds = big ? 3 : min(3, 1 + state.level / 3)
        let count = big ? 3 : Int.random(in: 1...max(1, maxNeeds), using: &rng)
        var needs: [Item] = []
        for _ in 0..<count {
            let chain = state.unlockedChains.randomElement(using: &rng) ?? "paint"
            let best = state.bestTier[chain] ?? 0
            let cap = (catalog.chain(chain)?.maxTier ?? 9) - 1
            // заказ чуть выше лучшего собранного: тянет вверх по цепочке, но остается достижимым
            let hi = min(cap, max(1, best + (big ? 2 : 1)))
            let lo = max(1, hi - 2)
            needs.append(Item(chain, Int.random(in: lo...hi, using: &rng)))
        }
        let value = needs.reduce(0) { $0 + $1.value }
        let mult = big ? 3 : 1
        let order = Order(id: state.nextOrderId,
                          villager: villager,
                          needs: needs.sorted { ($0.chain, $0.tier) < ($1.chain, $1.tier) },
                          coins: value * 4 * mult,
                          stars: (1 + value / 10) * mult,
                          xp: (2 + value / 4) * mult,
                          bigOfDay: big)
        state.nextOrderId += 1
        return order
    }

    /// Клетки поля, которые закрывают заказ (по одной на каждую нужду, если есть).
    public func matchingCells(for order: Order) -> [Int] {
        var used: Set<Int> = []
        var result: [Int] = []
        for need in order.needs {
            if let cell = state.cells.indices.first(where: { !used.contains($0) && state.cells[$0]?.item == need }) {
                used.insert(cell)
                result.append(cell)
            }
        }
        return result
    }

    /// Чего не хватает для заказа. Пусто - можно отдавать.
    public func missing(for order: Order) -> [Item] {
        var used: Set<Int> = []
        var result: [Item] = []
        for need in order.needs {
            if let cell = state.cells.indices.first(where: { !used.contains($0) && state.cells[$0]?.item == need }) {
                used.insert(cell)
            } else {
                result.append(need)
            }
        }
        return result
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
        for cell in matchingCells(for: order) { state.cells[cell] = nil }
        state.orders.remove(at: idx)
        state.coins += order.coins
        state.stars += order.stars
        state.passPoints += order.stars
        state.ordersTotal += 1
        state.piggyGems = min(Shop.piggyMax, state.piggyGems + Shop.piggyPerOrder * (order.bigOfDay ? 3 : 1))
        if order.bigOfDay { placeOrPend(.gift(balance.bigOrderGiftTier)) }
        events.append(.orderDelivered(id: order.id))
        addRacePoints(Game.racePoints(for: order) * (isGoldenHour ? 2 : 1))
        addSpins(order.bigOfDay ? 3 : 1)
        if order.bigOfDay {
            givePack(.silver)
        } else if random() < orderPackChance {
            givePack(.copper)
        }
        progressQuest(.order, 1)
        addXP(order.xp)
        refillOrders()
        return true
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
            events.append(.levelUp(state.level))
        }
    }
}
