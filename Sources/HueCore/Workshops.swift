import Foundation

/// «Мастерские долины» (Igor Dec 21, coin sink): every rescued villager opens a workshop on a
/// top-down valley map. A workshop is built and upgraded (levels 1–3) for coins and makes its own
/// goods while the player is away (1–8 h per batch). Goods go to the courier's delivery board:
/// three crates, each asking for a mix of goods and paying energy, gems, chests and card packs.
/// Hedgehog courier for coins: collects every workshop by himself for 24 h.
public enum Workshops {
    /// Villagers in the order their workshops open (by the location they first appear in).
    public static let order = ["willow", "mira", "toby", "bun", "pip", "brick", "plume", "gus"]
    public static let minLevel = 12
    /// Hours per batch.
    public static let cycleHours: [Double] = [1, 1.5, 2, 3, 4, 5, 6, 8]
    public static let buildCoins = [0, 900, 1500, 2500, 3500, 5000, 6500, 8000]
    public static let maxLevel = 3
    public static let deliverySlots = 3
    /// A finished crate is replaced after this.
    public static let deliveryCooldown: TimeInterval = 30 * 60
    public static let skipDeliveryCoins = 200
    public static let courierCoins = 1500
    public static let courierHours: Double = 24

    public static func index(_ v: String) -> Int { order.firstIndex(of: v) ?? 0 }
    public static func cycle(_ v: String) -> TimeInterval { cycleHours[index(v)] * 3600 }
    /// Goods per batch: 1, 2, 3 by level.
    public static func yield(level: Int) -> Int { max(0, level) }
    /// Stock waits for at most 4 batches.
    public static func capacity(level: Int) -> Int { 4 * yield(level: level) }
    /// Price to reach `level` (1 = build).
    public static func price(_ v: String, level: Int) -> Int {
        let b = buildCoins[index(v)]
        switch level {
        case 1: return b
        case 2: return max(2000, b * 3)
        default: return max(5000, b * 7)
        }
    }
}

public struct WorkshopState: Codable, Equatable {
    public var level = 0
    public var since: Date?
    public init(level: Int = 0, since: Date? = nil) { self.level = level; self.since = since }
}

/// A courier crate: which goods it wants and what it pays.
public struct Delivery: Codable, Equatable, Identifiable {
    public let id: Int
    public let needs: [String: Int]
    public let rewards: [OrderReward]
    /// A done crate waits empty until this moment.
    public var readyAt: Date?
    public init(id: Int, needs: [String: Int], rewards: [OrderReward], readyAt: Date? = nil) {
        self.id = id; self.needs = needs; self.rewards = rewards; self.readyAt = readyAt
    }
}

public extension Game {
    var workshopsOpen: Bool { state.level >= Workshops.minLevel }

    /// The villager has been met (their first location is reached).
    func workshopAvailable(_ v: String) -> Bool {
        guard let first = catalog.locations.firstIndex(where: { $0.villagers.contains(v) }) else { return false }
        return first <= state.locationIndex
    }

    func workshopLevel(_ v: String) -> Int { state.workshops[v]?.level ?? 0 }

    /// Goods waiting in the workshop now.
    func workshopReady(_ v: String) -> Int {
        guard let w = state.workshops[v], w.level > 0, let since = w.since else { return 0 }
        let batches = Int(max(0, now().timeIntervalSince(since)) / Workshops.cycle(v))
        return min(Workshops.capacity(level: w.level), batches * Workshops.yield(level: w.level))
    }

    /// Seconds to the next batch (nil when full or not built).
    func workshopNext(_ v: String) -> TimeInterval? {
        guard let w = state.workshops[v], w.level > 0, let since = w.since,
              workshopReady(v) < Workshops.capacity(level: w.level) else { return nil }
        let c = Workshops.cycle(v)
        let el = max(0, now().timeIntervalSince(since))
        return c - el.truncatingRemainder(dividingBy: c)
    }

    func workshopPrice(_ v: String) -> Int? {
        let l = workshopLevel(v)
        return l < Workshops.maxLevel ? Workshops.price(v, level: l + 1) : nil
    }

    /// Build (level 0 → 1) or upgrade a workshop for coins.
    @discardableResult
    func upgradeWorkshop(_ v: String) -> Bool {
        events = []
        guard workshopsOpen, workshopAvailable(v), let p = workshopPrice(v), pay(p, .coins) else { return false }
        collectWorkshop(v)
        var w = state.workshops[v] ?? WorkshopState()
        w.level += 1
        w.since = now()
        state.workshops[v] = w
        refreshDeliveries()
        return true
    }

    /// Takes the goods out; partial batch time is kept unless the workshop was full.
    @discardableResult
    func collectWorkshop(_ v: String) -> Int {
        guard var w = state.workshops[v], w.level > 0, let since = w.since else { return 0 }
        let n = workshopReady(v)
        guard n > 0 else { return 0 }
        if n >= Workshops.capacity(level: w.level) {
            w.since = now()
        } else {
            let batches = n / Workshops.yield(level: w.level)
            w.since = since.addingTimeInterval(Double(batches) * Workshops.cycle(v))
        }
        state.workshops[v] = w
        state.goods[v, default: 0] += n
        return n
    }

    var courierActive: Bool { (state.courierUntil ?? .distantPast) > now() }

    @discardableResult
    func hireCourier() -> Bool {
        events = []
        guard workshopsOpen, pay(Workshops.courierCoins, .coins) else { return false }
        let start = max(now(), state.courierUntil ?? now())
        state.courierUntil = start.addingTimeInterval(Workshops.courierHours * 3600)
        collectAllWorkshops()
        return true
    }

    func collectAllWorkshops() { for v in Workshops.order { collectWorkshop(v) } }

    /// Called from tick: courier collects, empty crates refill.
    internal func refreshWorkshops() {
        guard workshopsOpen else { return }
        if courierActive { collectAllWorkshops() }
        refreshDeliveries()
    }

    private var builtWorkshops: [String] { Workshops.order.filter { workshopLevel($0) > 0 } }

    internal func refreshDeliveries() {
        let built = builtWorkshops
        guard !built.isEmpty else { return }
        let t = now()
        for i in 0..<Workshops.deliverySlots {
            if i >= state.deliveries.count {
                state.deliveries.append(makeDelivery(built))
            } else if let r = state.deliveries[i].readyAt, r <= t {
                state.deliveries[i] = makeDelivery(built)
            }
        }
    }

    private func makeDelivery(_ built: [String]) -> Delivery {
        state.nextDeliveryId += 1
        var pool = built.shuffled(using: &rng)
        let kinds = min(pool.count, built.count >= 3 && random() < 0.5 ? 2 : 1 + (built.count >= 2 && random() < 0.5 ? 1 : 0))
        var needs: [String: Int] = [:]
        var total = 0
        for _ in 0..<max(1, kinds) {
            let v = pool.removeFirst()
            let l = workshopLevel(v)
            let n = Int.random(in: 2...(2 + 2 * l), using: &rng)
            needs[v] = n
            total += n * (Workshops.index(v) / 3 + 1)
        }
        // round 11: crates paid a regular player 330 energy a day on top of everything else
        var rewards: [OrderReward] = [.energy(2 * total)]
        if total >= 10 { rewards.append(.gems(min(4, total / 8))) }
        let roll = random()
        if roll < 0.3 { rewards.append(.pack(total >= 12 ? .silver : .copper)) }
        else if roll < 0.5 { rewards.append(.chest(.energy, min(1, total / 10))) }
        else if roll < 0.75 { rewards.append(.gift(min(2, total / 8))) }
        return Delivery(id: state.nextDeliveryId, needs: needs, rewards: rewards, readyAt: nil)
    }

    func canShip(_ index: Int) -> Bool {
        guard state.deliveries.indices.contains(index), state.deliveries[index].readyAt == nil else { return false }
        return state.deliveries[index].needs.allSatisfy { state.goods[$0.key, default: 0] >= $0.value }
    }

    @discardableResult
    func ship(_ index: Int) -> Bool {
        events = []
        guard canShip(index) else { return false }
        let d = state.deliveries[index]
        for (v, n) in d.needs { state.goods[v, default: 0] -= n }
        for r in d.rewards { pay(r, mult: 1) }
        state.deliveries[index].readyAt = now().addingTimeInterval(Workshops.deliveryCooldown)
        state.deliveriesDone += 1
        return true
    }

    /// Swap a crate the player doesn't like for a new one (coins).
    @discardableResult
    func skipDelivery(_ index: Int) -> Bool {
        events = []
        guard state.deliveries.indices.contains(index), pay(Workshops.skipDeliveryCoins, .coins) else { return false }
        state.deliveries[index] = makeDelivery(builtWorkshops)
        return true
    }
}
