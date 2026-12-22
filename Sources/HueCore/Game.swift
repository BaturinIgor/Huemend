import Foundation

/// Правила Huemend. Без UI: сцена и SwiftUI вызывают методы и проигрывают `events`.
/// Время и случайность передаются снаружи, поэтому все правила проверяются тестами.
public final class Game {
    public internal(set) var state: GameState
    public let catalog: Catalog
    public let balance: Balance
    public var now: () -> Date
    /// The player's offset from UTC in seconds (the app sets it): golden hours run on the local clock.
    public var utcOffset: TimeInterval = 0
    var rng: SplitMix64
    /// События последнего действия для анимаций, звуков и хаптики.
    public internal(set) var events: [GameEvent] = []
    /// Last breeze drop (not saved: at most one extra drop after a relaunch).
    var lastBreeze: Date?
    /// Calendar maths is slow and every tick asks for the month. Inside a quarter of an hour the answer
    /// cannot change (time zones are offset by multiples of 15 minutes), so it is kept here (not saved).
    private var calSlot = Int.min
    private var calForce = false
    private var calAlbum: (index: Int, daysLeft: Int) = (0, 0)
    private var calFountain = 0
    private var calWinter: Int?
    var calendarNow: (album: (index: Int, daysLeft: Int), fountain: Int, winter: Int?) {
        let t = now()
        let slot = Int(floor(t.timeIntervalSince1970 / 900))
        if slot != calSlot || calForce != Winter.force {
            calSlot = slot
            calForce = Winter.force
            calAlbum = Album.month(t)
            calFountain = Fountain.month(of: t)
            calWinter = Winter.season(at: t)
        }
        return (calAlbum, calFountain, calWinter)
    }

    public init(state: GameState? = nil,
                catalog: Catalog = .standard,
                balance: Balance = Balance(),
                seed: UInt64 = UInt64.random(in: 0...UInt64.max),
                now: @escaping () -> Date = Date.init) {
        self.catalog = catalog
        self.balance = balance
        self.now = now
        self.rng = SplitMix64(seed: seed)
        if let state, state.cells.count == balance.cellCount {
            self.state = state
            // older saves: empty locked cells get something real inside (genre look, Dec 20)
            let chains = self.state.unlockedChains.isEmpty ? (catalog.locations.first?.chains ?? ["paint"]) : self.state.unlockedChains
            for k in self.state.cells.indices {
                if case .fog(let layers, nil)? = self.state.cells[k] {
                    let hidden: Piece = k % 9 == 4 ? .chest(.energy, 0) : k % 9 == 0 ? .gift(0)
                        : .item(Item(chains[k % chains.count], 1 + (k * 7) % 4))
                    self.state.cells[k] = .fog(layers: layers, hidden: hidden)
                }
            }
        } else {
            self.state = Game.newState(catalog: catalog, balance: balance, now: now())
        }
        openBoxesByLevel()
        refillOrders()
        events = []
    }

    // MARK: - Новая игра

    /// Низ поля открыт, верх под серым туманом. Внизу два генератора первой локации
    /// и пары предметов, чтобы первое слияние было сразу.
    public static func newState(catalog: Catalog, balance: Balance, now: Date) -> GameState {
        let cols = balance.cols, rows = balance.rows
        var cells = [Piece?](repeating: nil, count: balance.cellCount)
        let chains = catalog.locations.first?.chains ?? []
        let fogRows = max(0, rows - 5)
        // Genre rule (Travel Town, Merge Restyle): the board is full from the first second.
        // Locked cells show the real thing inside: an item to aim for, a gift or a chest.
        for r in 0..<fogRows {
            for c in 0..<cols {
                let k = r * cols + c
                let hidden: Piece
                switch (r * 5 + c * 3) % 9 {
                case 0: hidden = .gift(0)
                case 4: hidden = .chest(.energy, 0)
                case 7: hidden = .chest(r % 2 == 0 ? .coins : .gems, 0)
                default:
                    let chain = chains.isEmpty ? "paint" : chains[(k + r) % chains.count]
                    hidden = .item(Item(chain, 1 + (k * 7 + r) % 4))
                }
                // far rows: gift boxes that open by player level, nearest row: ice with the piece visible
                cells[k] = .fog(layers: r < balance.boxRowLevels.count ? 2 : 1, hidden: hidden)
            }
        }
        let bottom = (rows - 1) * cols
        let mid = cols / 2
        for (i, chain) in chains.prefix(2).enumerated() {
            cells[bottom + (i == 0 ? mid - 1 : mid + 1)] = .generator(Generator(chain, 0))
        }
        if let first = chains.first {
            let row = (rows - 2) * cols
            // lone pieces only: the first pair comes from the player's own taps (tutorial)
            cells[row + mid - 2] = .item(Item(first, 1))
            if chains.count > 1 { cells[row + mid + 2] = .item(Item(chains[1], 1)) }
            // the open part is not empty either: single goals of higher tiers (no pairs),
            // a gift and an energy chest, spread over the middle rows
            let second = chains.count > 1 ? chains[1] : first
            // tiers 3+ only: early orders ask for 1–2, so nothing here is "deliverable" before the lesson
            let R = { (r: Int, c: Int) in (fogRows + r) * cols + c }
            // ~80 % full like the genre leaders: single goals of tier 3+ (no ready pairs), gifts, chests,
            // a rainbow drop; a few empty cells stay next to the workshops for the first taps
            let extras: [(Int, Piece)] = [
                (R(0, 0), .item(Item(second, 7))), (R(0, 1), .item(Item(first, 3))), (R(0, 2), .chest(.gems, 0)),
                (R(0, 3), .gift(0)), (R(0, 4), .item(Item(first, 8))), (R(0, 5), .item(Item(second, 3))),
                (R(0, 6), .chest(.coins, 1)),
                (R(1, 0), .item(Item(second, 5))), (R(1, 1), .gift(1)), (R(1, 2), .item(Item(first, 6))),
                (R(1, 3), .rainbow), (R(1, 4), .chest(.coins, 0)), (R(1, 5), .item(Item(second, 8))),
                (R(1, 6), .item(Item(first, 4))),
                (R(2, 0), .chest(.energy, 1)), (R(2, 1), .chest(.energy, 0)), (R(2, 3), .item(Item(second, 4))),
                (R(2, 5), .item(Item(first, 5))), (R(2, 6), .gift(2)),
                (R(3, 0), .item(Item(second, 6))), (R(3, 6), .item(Item(first, 7))),
            ]
            for (k, p) in extras where cells.indices.contains(k) && cells[k] == nil { cells[k] = p }
        }
        var state = GameState(cells: cells,
                              installedAt: now,
                              energy: balance.energyMax,
                              coins: balance.startCoins,
                              gems: balance.startGems,
                              storageSize: balance.storageSize,
                              nextPinataAt: now.addingTimeInterval(balance.pinataInterval / 2),
                              nextVisitorAt: now.addingTimeInterval(balance.visitorInterval / 2))
        state.unlockedChains = chains
        for chain in chains { state.bestTier[chain] = 0 }
        state.discovered = chains.map { Item($0, 0).key }
        return state
    }

    // MARK: - Клетки

    public func piece(at index: Int) -> Piece? {
        state.cells.indices.contains(index) ? state.cells[index] : nil
    }

    public func neighbors(of index: Int) -> [Int] {
        let cols = balance.cols
        let r = index / cols, c = index % cols
        var result: [Int] = []
        if r > 0 { result.append(index - cols) }
        if r < balance.rows - 1 { result.append(index + cols) }
        if c > 0 { result.append(index - 1) }
        if c < cols - 1 { result.append(index + 1) }
        return result
    }

    func distance(_ a: Int, _ b: Int) -> Int {
        let cols = balance.cols
        let dr = a / cols - b / cols, dc = a % cols - b % cols
        return dr * dr + dc * dc
    }

    /// Ближайшая пустая клетка к данной.
    public func nearestEmpty(to index: Int) -> Int? {
        state.cells.indices
            .filter { state.cells[$0] == nil }
            .min { (distance($0, index), $0) < (distance($1, index), $1) }
    }

    public var emptyCount: Int { state.cells.filter { $0 == nil }.count }

    func random() -> Double { Double.random(in: 0..<1, using: &rng) }

    // MARK: - Время: энергия, гости, пиньята

    /// Интервал восстановления энергии: первые дни без стены, VIP вдвое быстрее.
    public var regenInterval: TimeInterval {
        let t = now()
        var interval = t.timeIntervalSince(state.installedAt) < balance.graceDuration ? balance.graceRegen : balance.energyRegen
        if isVIP { interval /= 2 }
        return interval
    }

    public var isVIP: Bool { (state.vipUntil ?? .distantPast) > now() }
    /// A clock moved back can't stretch the 20 s frenzy into hours.
    public var isFrenzy: Bool {
        guard let u = state.frenzyUntil else { return false }
        let left = u.timeIntervalSince(now())
        return left > 0 && left <= balance.frenzyDuration + 1
    }
    public var isLuckyBoost: Bool { (state.luckyBoostUntil ?? .distantPast) > now() }

    /// Сколько секунд до следующей единицы энергии (nil - энергия полная).
    public var nextEnergyIn: TimeInterval? {
        guard state.energy < energyCap else { return nil }
        return max(0, state.energyUpdatedAt.addingTimeInterval(regenInterval).timeIntervalSince(now()))
    }

    public func refreshEnergy() {
        let t = now()
        if state.energyUpdatedAt > t { state.energyUpdatedAt = t }
        guard state.energy < energyCap else {
            state.energyUpdatedAt = t
            return
        }
        let interval = regenInterval
        let gained = Int(t.timeIntervalSince(state.energyUpdatedAt) / interval)
        guard gained > 0 else { return }
        let room = energyCap - state.energy
        if gained >= room {
            state.energy = energyCap
            state.energyUpdatedAt = t
        } else {
            state.energy += gained
            state.energyUpdatedAt = state.energyUpdatedAt.addingTimeInterval(Double(gained) * interval)
        }
    }

    /// Энергия сверх максимума разрешена (покупки, уровни).
    public func addEnergy(_ amount: Int) {
        refreshEnergy()
        state.energy += amount
    }

    /// Вызывать по таймеру (раз в секунду): гости уходят и приходят, прилетает пиньята.
    /// Возвращает события, чтобы сцена их показала.
    @discardableResult
    public func update() -> [GameEvent] {
        events = []
        tick()
        return events
    }

    func tick() {
        let t = now()
        refreshEnergy()
        // гости уходят, пузыри лопаются
        for i in state.cells.indices {
            if case .visitor(let v)? = state.cells[i], v.leavesAt <= t {
                state.cells[i] = nil
                events.append(.visitorLeft(cell: i))
            }
            if case .bubble(_, let until)? = state.cells[i], until <= t {
                state.cells[i] = nil
                events.append(.bubblePopped(cell: i))
            }
        }
        placePendingGenerators()
        breeze(at: t)
        refreshWinter()
        refreshWorkshops()
        refreshFountain()
        refreshLadder()
        refreshRace()
        refreshQuests()
        refreshAlbum()
        // пиньята
        if t >= state.nextPinataAt {
            let hasPinata = state.cells.contains { if case .pinata? = $0 { return true }; return false }
            if !hasPinata, let cell = randomEmptyCell() {
                state.cells[cell] = .pinata(hits: balance.pinataHits)
                events.append(.pinataArrived(cell: cell))
                state.nextPinataAt = t.addingTimeInterval(balance.pinataInterval * (isWeekend ? 0.5 : 1))
            } else {
                state.nextPinataAt = t.addingTimeInterval(60)
            }
        }
        // гость
        if t >= state.nextVisitorAt {
            let hasVisitor = state.cells.contains { if case .visitor? = $0 { return true }; return false }
            if !hasVisitor, emptyCount >= 3, let cell = randomEmptyCell(), let kind = catalog.visitors.randomElement(using: &rng) {
                let wants = visitorWish()
                state.cells[cell] = .visitor(Visitor(kind: kind, wants: wants, leavesAt: t.addingTimeInterval(balance.visitorStay)))
                events.append(.visitorArrived(cell: cell))
                state.nextVisitorAt = t.addingTimeInterval(balance.visitorInterval)
            } else {
                state.nextVisitorAt = t.addingTimeInterval(60)
            }
        }
    }

    /// Share of the open board (no fog/boxes) that holds something.
    public var boardFill: Double {
        var open = 0, used = 0
        for c in state.cells {
            if case .fog? = c { continue }
            open += 1
            if c != nil { used += 1 }
        }
        return open == 0 ? 1 : Double(used) / Double(open)
    }

    /// r5: "the board empties after a minute" (owner: «пусто, скучно»). When less than 40 % of the
    /// open board is used, the breeze brings a free first-tier item every 8 s, 40 a day at most.
    /// Tier 0 is worth half a tap of energy, so a day's cap is ~20 energy: a small gift, no farm.
    func breeze(at t: Date) {
        guard state.level >= 2, boardFill < balance.breezeFill else { return }
        if let last = lastBreeze, t.timeIntervalSince(last) < balance.breezeEvery, t >= last { return }
        let day = t.utcDay
        if state.breezeDay != day { state.breezeDay = day; state.breezeCount = 0 }
        guard state.breezeCount < balance.breezeDaily, let cell = randomEmptyCell() else { return }
        let chain = state.unlockedChains.randomElement(using: &rng) ?? "paint"
        let item = Item(chain, 0, randomPrimary())
        state.cells[cell] = .item(item)
        state.breezeCount += 1
        lastBreeze = t
        events.append(.spawned(cell: cell, item: item))
        discover(item)
    }

    func randomEmptyCell() -> Int? {
        state.cells.indices.filter { state.cells[$0] == nil }.randomElement(using: &rng)
    }

    /// Гость просит то, что можно собрать за пару минут: на 1-2 ступени ниже лучшей.
    func visitorWish() -> Item {
        let chain = state.unlockedChains.randomElement(using: &rng) ?? "paint"
        let best = state.bestTier[chain] ?? 0
        let hi = max(1, min(4, best - 1))
        return Item(chain, Int.random(in: 1...hi, using: &rng))
    }

    // MARK: - Тап: генератор и подарок

    /// Тап по клетке: генератор выдает предмет, подарок открывается.
    @discardableResult
    public func tap(at index: Int) -> Bool {
        events = []
        tick()
        switch piece(at: index) {
        case .generator(let g)?: return spawn(from: index, generator: g)
        case .gift(let tier)?: return openGift(at: index, tier: tier)
        case .chest(let kind, let tier)?: openChest(at: index, kind: kind, tier: tier); return true
        case .bubble(let item, _)?: return buyBubble(at: index, item: item)
        default: return false
        }
    }

    /// Gem price of a bubble: grows with the tier, cheap enough to be an impulse.
    /// Priced by the item's value (2^tier): cheap low tiers, dear high ones (r5 balance).
    public static func bubblePrice(_ item: Item) -> Int { max(2, ((1 << max(0, item.tier)) + 7) / 8) }

    func buyBubble(at index: Int, item: Item) -> Bool {
        let price = Game.bubblePrice(item)
        guard state.gems >= price else { return false }
        state.gems -= price
        state.cells[index] = .item(item)
        events.append(.bubbleBought(cell: index, item: item))
        return true
    }

    /// After a merge: now and then a bubble with a copy of the result floats up next to it.
    func maybeBubble(near cell: Int, result: Item) {
        guard state.level >= balance.bubbleMinLevel, result.tier >= balance.bubbleMinTier,
              !state.cells.contains(where: { if case .bubble? = $0 { return true }; return false }),
              random() < balance.bubbleChance, let spot = nearestEmpty(to: cell) else { return }
        state.cells[spot] = .bubble(result, until: now().addingTimeInterval(balance.bubbleLife))
        events.append(.bubbleAppeared(cell: spot, item: result))
    }

    func spawn(from index: Int, generator g: Generator) -> Bool {
        let frenzy = isFrenzy
        guard nearestEmpty(to: index) != nil else { return false }
        // boost: ×2/×4/×8 energy for an item 1/2/3 tiers higher (never past the chain's top)
        let boost = boostOptions.contains(state.spawnBoost) ? state.spawnBoost : 1
        // workshop level: a small chance the tap is free (coin sink pays back in energy)
        let lvl = genLevel(g.chain)
        let cost = frenzy || (lvl > 0 && random() < Market.genFreeChance * Double(lvl)) ? 0 : boost
        if cost > 0 {
            guard state.energy >= cost else { return false }
            if state.energy == energyCap { state.energyUpdatedAt = now() }
            state.energy -= cost
            // the 5-hour window opens with the first paid tap of the day, not with the first launch (r10)
            refreshMarathon()
            marathonSpend(cost)
        }
        // the lift is paid for with energy: free Rainbow Rush taps never lift (r5 speedrunner hole)
        let lift = cost == 0 ? 0 : boost >= 8 ? 3 : boost >= 4 ? 2 : boost >= 2 ? 1 : 0
        progressQuest(.spawn, 1)
        // в раже генераторы бесплатны и выдают по два предмета
        for _ in 0..<(frenzy ? 2 : 1) {
            guard let cell = nearestEmpty(to: index) else { break }
            if random() < balance.giftDropChance {
                state.cells[cell] = .gift(0)
                events.append(.giftDropped(cell: cell, tier: 0))
            } else {
                let top = catalog.chain(g.chain)?.maxTier ?? 9
                let item = Item(g.chain, min(top - 1, rollTier(g) + lift), randomPrimary())
                state.cells[cell] = .item(item)
                events.append(.spawned(cell: cell, item: item))
                discover(item)
            }
        }
        return true
    }

    /// Цвета открываются со 2-й локации: до этого все предметы натуральные.
    public var colorsUnlocked: Bool { state.locationIndex >= 1 }

    func randomPrimary() -> PaintColor? {
        colorsUnlocked ? PaintColor.primaries.randomElement(using: &rng) : nil
    }

    func rollTier(_ g: Generator) -> Int {
        var tier = 0
        let bonus = Market.genTierBonus * Double(genLevel(g.chain))
        if random() < balance.generatorUpgradeChance * Double(g.tier) + bonus { tier = 1 }
        if g.tier >= 3, random() < 0.08 * Double(g.tier - 2) { tier = 2 }
        return min(tier, (catalog.chain(g.chain)?.maxTier ?? 9))
    }

    /// Подарок ступени t дает t+2 предметов: чем больше подарок, тем выше ступени.
    func openGift(at index: Int, tier: Int) -> Bool {
        let count = tier + 2
        guard emptyCount + 1 >= count else { return false }
        state.cells[index] = nil
        var cells: [Int] = []
        for k in 0..<count {
            guard let cell = nearestEmpty(to: index) else { break }
            let chain = state.unlockedChains.randomElement(using: &rng) ?? "paint"
            let maxTier = catalog.chain(chain)?.maxTier ?? 9
            let t = min(maxTier, Int.random(in: 0...(tier + 1), using: &rng) + (k == 0 ? 1 : 0))
            let item = Item(chain, t, randomPrimary())
            state.cells[cell] = .item(item)
            cells.append(cell)
            discover(item)
        }
        events.append(.giftOpened(cell: index, items: cells))
        return true
    }

    /// Содержимое сундуков по ступеням: маленький, средний, большой.
    public static func chestAmount(_ kind: ChestKind, tier: Int) -> Int {
        let t = max(0, min(2, tier))
        switch kind {
        // round 11: two small ones merged gave +50 %; now +20-25 %, still worth the patience
        case .energy: return [25, 60, 150][t]
        case .gems: return [3, 10, 25][t]
        case .coins: return [100, 300, 800][t]
        }
    }

    func openChest(at index: Int, kind: ChestKind, tier: Int) {
        let amount = Game.chestAmount(kind, tier: tier)
        switch kind {
        case .energy: addEnergy(amount)
        case .gems: state.gems += amount
        case .coins: state.coins += amount
        }
        state.cells[index] = nil
        events.append(.chestOpened(cell: index, kind: kind, amount: amount))
        progressQuest(.chest, 1)
    }

    // MARK: - Перетаскивание и слияние

    /// Перетаскивание from -> to. Одинаковые предметы сливаются (пять дают два), генераторы и подарки
    /// сливаются со своими, предмет кормит гостя, иначе обмен местами или перенос.
    @discardableResult
    public func move(from: Int, to: Int) -> Bool {
        events = []
        tick()
        guard from != to, state.cells.indices.contains(from), state.cells.indices.contains(to),
              let a = state.cells[from], a.isMovable else { return false }
        let b = state.cells[to]
        switch (a, b) {
        case (_, nil):
            state.cells[to] = a
            state.cells[from] = nil
            events.append(.moved(from, to))
            return true
        case (.item(let x), .item(let y)?) where x.sameKind(y) && x.tier < (catalog.chain(x.chain)?.maxTier ?? 9):
            mergeItems(from: from, to: to, item: x, onto: y)
            return true
        case (.item(let x), .fog(1, .item(let y)?)?) where x.sameKind(y) && x.tier < (catalog.chain(x.chain)?.maxTier ?? 9):
            // a matching item frees the locked one and merges with it
            state.cells[to] = .item(y)
            events.append(.fogCleared(cell: to))
            mergeItems(from: from, to: to, item: x, onto: y)
            return true
        case (.item(let x), .visitor(let v)?) where x.sameKind(v.wants):
            feedVisitor(from: from, at: to)
            return true
        case (.generator(let x), .generator(let y)?) where x == y && x.tier + 1 < (catalog.chain(x.chain)?.generatorTiers ?? 5):
            let result = Generator(x.chain, x.tier + 1)
            state.cells[from] = nil
            state.cells[to] = .generator(result)
            events.append(.generatorMerged(cell: to, result: result))
            afterMerge(at: to)
            return true
        case (.gift(let x), .gift(let y)?) where x == y && x < 3:
            state.cells[from] = nil
            state.cells[to] = .gift(x + 1)
            events.append(.giftMerged(cell: to, tier: x + 1))
            afterMerge(at: to)
            return true
        case (.rainbow, .item(let y)?) where y.tier < (catalog.chain(y.chain)?.maxTier ?? 9):
            let result = Item(y.chain, y.tier + 1, y.color)
            state.cells[from] = nil
            state.cells[to] = .item(result)
            events.append(.upgraded(cell: to))
            discover(result)
            afterMerge(at: to)
            return true
        case (.chest(let k1, let t1), .chest(let k2, let t2)?) where k1 == k2 && t1 == t2 && t1 < 2:
            state.cells[from] = nil
            state.cells[to] = .chest(k1, t1 + 1)
            events.append(.chestMerged(cell: to, kind: k1, tier: t1 + 1))
            afterMerge(at: to)
            return true
        case (_, let other?) where other.isMovable:
            state.cells[from] = other
            state.cells[to] = a
            events.append(.swapped(from, to))
            return true
        default:
            return false
        }
    }

    /// Связная группа одинаковых предметов, начиная с start (без исключенной клетки).
    func group(of item: Item, from start: Int, excluding: Int) -> [Int] {
        var seen: Set<Int> = [start, excluding]
        var queue = [start]
        var result: [Int] = []
        while let cell = queue.popLast() {
            result.append(cell)
            for n in neighbors(of: cell) where !seen.contains(n) {
                seen.insert(n)
                if let i = state.cells[n]?.item, i.sameKind(item) { queue.append(n) }
            }
        }
        return result
    }

    func mergeItems(from: Int, to: Int, item: Item, onto target: Item) {
        let maxTier = catalog.chain(item.chain)?.maxTier ?? 9
        let same = group(of: item, from: to, excluding: from)
        if same.count + 1 >= 5 {
            // Five alike: THREE of the next tier (two ordinary pairs would give two and leave one).
            // The fifth piece is a bonus, never a loss (Igor, Dec 20).
            let others = same.filter { $0 != to }
                .sorted { (distance($0, to), $0) < (distance($1, to), $1) }
                .prefix(3)
            let result = Item(item.chain, item.tier + 1, PaintColor.mix(item.color, target.color))
            state.cells[from] = nil
            for c in others { state.cells[c] = nil }
            state.cells[to] = .item(result)
            let second = others.first ?? from
            state.cells[second] = .item(result)
            let third = others.dropFirst().first ?? from
            if third != second { state.cells[third] = .item(result) }
            events.append(.mergedFive(cells: [to, second, third], result: result))
            if item.chain == Winter.chain { winterMerged(tier: result.tier, count: third != second ? 3 : 2) }
            state.mergesTotal += 3
            discover(result)
            afterMerge(at: to)
            return
        }
        var tier = item.tier + 1
        let luck = balance.luckyChance * (isLuckyBoost ? 3 : 1) * (isGoldenHour ? 2 : 1)
        var lucky = false
        if tier + 1 <= maxTier, tier <= balance.luckyMaxTier, random() < luck {
            tier += 1
            lucky = true
        }
        let result = Item(item.chain, tier, PaintColor.mix(item.color, target.color))
        state.cells[from] = nil
        state.cells[to] = .item(result)
        events.append(lucky ? .lucky(cell: to, result: result) : .merged(cell: to, result: result))
        if item.chain == Winter.chain { winterMerged(tier: result.tier) }
        state.mergesTotal += 1
        if lucky { discover(Item(item.chain, tier - 1)) }
        discover(result)
        afterMerge(at: to)
        maybeBubble(near: to, result: result)
    }

    /// Level a closed box waits for, nil once it can be opened (or for ice/other cells).
    public func boxLevel(_ cell: Int) -> Int? {
        guard case .fog(let layers, _)? = state.cells[cell], layers >= 2 else { return nil }
        let row = cell / balance.cols
        guard row < balance.boxRowLevels.count else { return nil }
        let need = balance.boxRowLevels[row]
        return state.level >= need ? nil : need
    }

    /// Boxes whose level has come turn into ice (piece visible, one merge next to it opens it).
    func openBoxesByLevel() {
        for k in state.cells.indices {
            if case .fog(let layers, let hidden)? = state.cells[k], layers >= 2, boxLevel(k) == nil,
               k / balance.cols < balance.boxRowLevels.count {
                state.cells[k] = .fog(layers: 1, hidden: hidden)
                events.append(.fogThinned(cell: k, layersLeft: 1))
            }
        }
    }

    /// После любого слияния: туман и пиньята рядом получают удар, растет шкала комбо.
    func afterMerge(at cell: Int) {
        for n in neighbors(of: cell) {
            switch state.cells[n] {
            case .fog(let layers, let hidden)? where boxLevel(n) == nil:
                if layers <= 1 {
                    state.cells[n] = hidden
                    events.append(.fogCleared(cell: n))
                    if case .item(let i)? = hidden { discover(i) }
                } else {
                    state.cells[n] = .fog(layers: layers - 1, hidden: hidden)
                    events.append(.fogThinned(cell: n, layersLeft: layers - 1))
                }
            case .pinata(let hits)?:
                if hits <= 1 {
                    burstPinata(at: n)
                } else {
                    state.cells[n] = .pinata(hits: hits - 1)
                    events.append(.pinataHit(cell: n, hitsLeft: hits - 1))
                }
            default:
                break
            }
        }
        bumpCombo()
        progressQuest(.merge, 1)
    }

    func burstPinata(at index: Int) {
        state.cells[index] = nil
        var cells: [Int] = []
        for k in 0..<balance.pinataDrops {
            guard let cell = nearestEmpty(to: index) else { break }
            if k == 0 {
                state.cells[cell] = .gift(1)
            } else if k == 1 {
                state.cells[cell] = .chest(.energy, 0)
            } else {
                let chain = state.unlockedChains.randomElement(using: &rng) ?? "paint"
                let item = Item(chain, Int.random(in: 1...2, using: &rng), randomPrimary())
                state.cells[cell] = .item(item)
                discover(item)
            }
            cells.append(cell)
        }
        events.append(.pinataBurst(cell: index, items: cells))
        addBrushes(1)
    }

    func bumpCombo() {
        let t = now()
        guard !isFrenzy else { return }
        if state.frenzyDay != t.utcDay { state.frenzyDay = t.utcDay; state.frenzyCount = 0 }
        // every rush earned today makes the next one as much longer to fill
        let slow = 1 + balance.frenzyFatigue * Double(state.frenzyCount)
        let step = balance.comboPerMerge / slow, chain = balance.comboChainBonus / slow
        if let last = state.lastMergeAt, t.timeIntervalSince(last) <= balance.comboWindow {
            state.combo += step + chain
        } else if let last = state.lastMergeAt, t.timeIntervalSince(last) > balance.comboWindow * 4 {
            state.combo = step
        } else {
            state.combo += step
        }
        state.lastMergeAt = t
        if state.combo >= 1 {
            state.frenzyCount += 1
            startFrenzy()
        } else {
            events.append(.comboChanged(state.combo))
        }
    }

    func startFrenzy() {
        let until = now().addingTimeInterval(balance.frenzyDuration)
        state.frenzyUntil = until
        state.combo = 0
        events.append(.comboChanged(0))
        events.append(.frenzyStarted(until: until))
    }

    func feedVisitor(from: Int, at index: Int) {
        state.cells[from] = nil
        state.visitorsFed += 1
        let gems = balance.visitorGems
        state.gems += gems
        // каждый третий гость оставляет подарок
        var gift: Int?
        if state.visitorsFed % 3 == 0 {
            gift = 1
            state.cells[index] = .gift(1)
        } else {
            state.cells[index] = .chest(state.visitorsFed % 3 == 1 ? .coins : .energy, 0)
        }
        events.append(.visitorFed(cell: index, gems: gems, gift: gift))
        progressQuest(.visitor, 1)
    }

    // MARK: - Альбом

    func discover(_ item: Item) {
        if item.tier > (state.bestTier[item.chain] ?? -1) { state.bestTier[item.chain] = item.tier }
        guard !state.discovered.contains(item.key) else { return }
        state.discovered.append(item.key)
        events.append(.discovered(item))
        if let chain = catalog.chain(item.chain),
           (0..<chain.tiers).allSatisfy({ state.discovered.contains(Item(chain.id, $0).key) }) {
            events.append(.chainCompleted(chain.id))
        }
    }

    public func isChainComplete(_ id: String) -> Bool {
        guard let chain = catalog.chain(id) else { return false }
        return (0..<chain.tiers).allSatisfy { state.discovered.contains(Item(id, $0).key) }
    }

    /// Награда за полную цепочку в альбоме: кристаллы и большой подарок.
    @discardableResult
    public func claimChainReward(_ id: String) -> Bool {
        events = []
        guard isChainComplete(id), !state.chainRewardsClaimed.contains(id) else { return false }
        state.chainRewardsClaimed.append(id)
        state.gems += 50
        placeOrPend(.gift(2))
        return true
    }

    /// Кладет награду на поле у нижнего центра. Если места нет, награда уходит на склад
    /// (даже сверх размера склада: награды не теряются, просто пока нельзя убрать новое).
    func placeOrPend(_ piece: Piece) {
        let center = (balance.rows - 1) * balance.cols + balance.cols / 2
        if let cell = nearestEmpty(to: center) {
            state.cells[cell] = piece
        } else {
            state.storage.append(piece)
        }
    }

    // MARK: - Склад и продажа

    /// Убрать на склад что угодно подвижное.
    @discardableResult
    public func store(at index: Int) -> Bool {
        guard let p = piece(at: index), p.isMovable, state.storage.count < state.storageSize else { return false }
        state.storage.append(p)
        state.cells[index] = nil
        return true
    }

    /// Достать со склада в ближайшую к низу свободную клетку (или в клетку near).
    @discardableResult
    public func retrieve(storageIndex: Int, near: Int? = nil) -> Int? {
        let target = near ?? (balance.rows - 1) * balance.cols + balance.cols / 2
        guard state.storage.indices.contains(storageIndex), let cell = nearestEmpty(to: target) else { return nil }
        state.cells[cell] = state.storage.remove(at: storageIndex)
        return cell
    }

    /// Цена следующего места на складе в кристаллах (nil - склад максимальный).
    public var storageSlotPrice: Int? { storageSlotCost?.price }

    /// Next storage slot: the first ones for coins, then gems (nil = storage is full size).
    public var storageSlotCost: (price: Int, currency: Currency)? {
        let prices = [10, 15, 20, 30, 40, 50, 60, 75, 90, 110, 130, 150, 175, 200, 250, 300, 350, 400, 500, 600]
        let bought = state.storageSize - balance.storageSize
        let coinN = Market.storageCoinPrices.count
        if bought < coinN { return (Market.storageCoinPrices[bought], .coins) }
        let g = bought - coinN
        return g < prices.count ? (prices[g], .gems) : nil
    }

    @discardableResult
    public func buyStorageSlot() -> Bool {
        guard let c = storageSlotCost, pay(c.price, c.currency) else { return false }
        state.storageSize += 1
        return true
    }

    @discardableResult
    public func sell(at index: Int) -> Int {
        guard let item = piece(at: index)?.item else { return 0 }
        state.cells[index] = nil
        state.coins += item.value
        return item.value
    }

    /// Undo of a sale: the item goes back to the same empty cell and the coins are returned.
    @discardableResult
    public func unsell(at index: Int, item: Item) -> Bool {
        guard state.cells.indices.contains(index), state.cells[index] == nil, state.coins >= item.value else { return false }
        state.coins -= item.value
        state.cells[index] = .item(item)
        return true
    }

    // MARK: - Генераторы новых цепочек

    func unlockChain(_ id: String) {
        guard !state.unlockedChains.contains(id) else { return }
        state.unlockedChains.append(id)
        state.bestTier[id] = max(state.bestTier[id] ?? 0, 0)
        if !state.discovered.contains(Item(id, 0).key) { state.discovered.append(Item(id, 0).key) }
        state.pendingGenerators.append(id)
        events.append(.chainUnlocked(id))
        placePendingGenerators()
    }

    func placePendingGenerators() {
        let center = (balance.rows - 1) * balance.cols + balance.cols / 2
        while let chain = state.pendingGenerators.first, let cell = nearestEmpty(to: center) {
            state.cells[cell] = .generator(Generator(chain, 0))
            state.pendingGenerators.removeFirst()
        }
    }

    // MARK: - Для тестов

    func testSet(_ index: Int, _ piece: Piece?) { state.cells[index] = piece }
    func testClearBoard() { state.cells = [Piece?](repeating: nil, count: balance.cellCount) }
    func testMutate(_ f: (inout GameState) -> Void) { f(&state) }

    /// Cloud restore on a fresh install: adopt a saved state (same board size only).
    @discardableResult
    public func adopt(_ saved: GameState) -> Bool {
        guard saved.cells.count == balance.cellCount else { return false }
        state = saved
        refreshEnergy()
        return true
    }
}
