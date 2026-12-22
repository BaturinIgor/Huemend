//
//  GameStore.swift
//  Owns the HueCore Game, saves it, ticks it once a second and turns core events into
//  visual effects (FX) the board and HUD play: pops, bursts, flights, rising-pitch sounds.
//

import SwiftUI
import Combine
import StoreKit
import HueCore

/// One visual effect on the board, keyed by cell.
struct BoardFX: Identifiable, Equatable {
    enum Kind: Equatable { case burst(big: Bool), poof, lucky, ring, paint(Color, big: Bool) }
    let id = UUID()
    let cell: Int
    let kind: Kind
    var isPaint: Bool { if case .paint = kind { return true }; return false }
}

/// Something flying across the screen (item from a generator, stars to the HUD).
struct Flight: Identifiable, Equatable {
    enum Target: Equatable { case cell(Int), hud(String) }
    let id = UUID()
    let sprite: String
    let from: Int          // board cell
    let to: Target
    let count: Int
}

/// Short floating text ("+12", "Lucky!", "x2").
struct FloatText: Identifiable, Equatable {
    let id = UUID()
    let cell: Int
    let text: String
    let gold: Bool
}

enum Overlay: Equatable {
    case levelUp(Int)
    case noEnergy
    case chain(String)
    case chapter(String, finale: Bool)
    case settings
    case storage
    case shop
    case offer(Offer.Reason)
    case daily
    case race
    case raceChest(Int)
    case miniGame
    case album(Int?)
    case marathon
    case winter
    case workshops
    case fountain
    case wardrobe
    case studio
    case gallery
    case lottery
    case ladder
    case calendar
}

@MainActor
final class GameStore: ObservableObject {
    static let shared = GameStore()

    let game: Game
    @Published private(set) var rev = 0
    @Published var tutorial: TutorialState
    /// Popups wait in line: a chapter finale is never replaced by "level up" or "new chain".
    private var popupQueue: [Overlay] = []
    private var reviewPending = false
    /// While the finale of a location is on screen the valley keeps showing that location.
    @Published var heldLocation: String?

    func present(_ o: Overlay) {
        if case .offer(let r) = o { Track.log("offer_shown", ["reason": "\(r)"]) }
        if overlay == nil { overlay = o; return }
        if overlay == o || popupQueue.contains(o) { return }
        popupQueue.append(o)
        popupQueue.sort { Self.priority($0) > Self.priority($1) }
    }

    private static func priority(_ o: Overlay) -> Int {
        switch o {
        case .chapter: return 5
        case .levelUp: return 4
        case .chain: return 3
        case .offer: return 1
        default: return 2
        }
    }

    /// Called whenever a popup closes: shows the next one, or the pending rating request.
    func popupClosed() {
        if case .chapter(_, finale: true)? = lastOverlay { heldLocation = nil }
        guard overlay == nil else { return }
        if !popupQueue.isEmpty {
            let next = popupQueue.removeFirst()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                guard let self else { return }
                if self.overlay == nil { self.overlay = next } else { self.popupQueue.insert(next, at: 0) }
            }
        } else if reviewPending {
            reviewPending = false
            askReview()
        }
    }
    private var lastOverlay: Overlay?
    @Published var screen: Screen = .board
    @Published var overlay: Overlay? {
        didSet {
            lastAction = Date()   // a pop-up opening or closing counts as "the player is here"
            if oldValue != nil, overlay == nil {
                lastOverlay = oldValue
                popupClosed()
            }
        }
    }
    @Published var fx: [BoardFX] = []
    @Published var flights: [Flight] = []
    @Published var floats: [FloatText] = []
    /// Cells whose piece waits for a flight to land (hidden until then).
    @Published var hidden: Set<Int> = []
    /// Cell -> pop counter: a change makes the piece squash and spring.
    @Published var pops: [Int: Int] = [:]
    /// Idle beat (every few seconds): generators wobble, a mergeable pair twinkles.
    @Published var idleBeat = 0
    @Published var hintPair: [Int] = []
    /// Cells lit after a tap on an order: what it needs, or the closest items to merge toward it.
    @Published var focusCells: [Int] = []
    /// A villager's line under their order card (ask on tap, thanks on delivery).
    @Published var orderLine: OrderLine?
    struct OrderLine: Equatable { let order: Int; let key: String; let id = UUID() }

    func focusOrder(_ o: Order) {
        Sound.play(.click)
        var cells = Set(game.matchingCells(for: o))
        let st = game.state
        for need in game.missing(for: o) {
            var best: [(Int, Int)] = []
            for (i, p) in st.cells.enumerated() {
                if case .item(let x)? = p, x.chain == need.chain, x.tier < need.tier { best.append((i, x.tier)) }
            }
            let top = best.map(\.1).max()
            cells.formUnion(best.filter { $0.1 == top }.prefix(2).map(\.0))
        }
        focusCells = Array(cells)
        showOrderLine(o, "ask")
        let snapshot = focusCells
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            if self?.focusCells == snapshot { self?.focusCells = [] }
        }
    }

    func showOrderLine(_ o: Order, _ kind: String) {
        let line = OrderLine(order: o.id, key: "order.\(o.villager).\(kind)")
        orderLine = line
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
            if self?.orderLine == line { self?.orderLine = nil }
        }
    }
    /// HUD counters that just changed bounce.
    @Published var hudBump: [String: Int] = [:]
    @Published var plumLine: String?
    @Published var waveLocation: String?

    enum Screen { case board, valley }

    private var timer: AnyCancellable?
    private var lastAction = Date()
    private var comboSteps = 0
    /// Merge streak (r5 dopamine: "no escalation"): merges less than 2.5 s apart.
    private var streak = 0
    private var lastMergeAt = Date.distantPast

    private func streakStep(_ cell: Int) {
        let t = Date()
        streak = t.timeIntervalSince(lastMergeAt) < 2.5 ? streak + 1 : 1
        lastMergeAt = t
        let key: String?
        switch streak {
        case 3: key = "fx.nice"
        case 6: key = "fx.great"
        case 10, 15, 20, 30: key = "fx.amazing"
        default: key = nil
        }
        guard let key else { return }
        floats.append(FloatText(cell: cell, text: L10n.t(key), gold: streak >= 6))
        Sound.play(.sparkle, pitch: Float(min(6, streak / 3)), volume: 0.7)
        if streak >= 10 { fx.append(BoardFX(cell: cell, kind: .lucky)); Haptic.rigid() }
    }
    private let saveKey = "huemend.state.v1"
    private let tutKey = "huemend.tutorial.v1"
    var isPreview = false

    init(preview: GameState? = nil, tutorial: TutorialState? = nil) {
        Game.miniGamesLive = true
        var loaded: GameState? = preview
        if loaded == nil, let data = UserDefaults.standard.data(forKey: "huemend.state.v1") {
            loaded = try? GameState.decoded(data)
        }
        game = Game(state: loaded)
        game.utcOffset = TimeInterval(TimeZone.current.secondsFromGMT())
        if let tutorial {
            self.tutorial = tutorial
        } else if let d = UserDefaults.standard.data(forKey: "huemend.tutorial.v1"),
                  let t = try? JSONDecoder().decode(TutorialState.self, from: d) {
            self.tutorial = t
        } else {
            var t = TutorialState()
            t.finishIntro(skipped: true)
            if game.state.level >= 3 || !game.state.restored.isEmpty { t.markDone() }
            self.tutorial = t
        }
        isPreview = preview != nil
        if !isPreview { start() }
        if !isPreview, UserDefaults.standard.data(forKey: "huemend.state.v1") == nil {
            Cloud.shared.pullIfFresh { [weak self] cloud in
                guard let self, cloud.level > self.game.state.level || cloud.restored.count > self.game.state.restored.count else { return }
                guard self.game.adopt(cloud) else { return }
                var t = TutorialState(); t.finishIntro(skipped: true); t.markDone()
                self.tutorial = t
                self.plumLine = nil
                self.rev += 1
                self.save()
            }
        }
        plumLine = tutorialLine
    }

    var state: GameState { game.state }

    func start() {
        timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            self?.tick()
        }
    }

    private var ticks = 0
    /// Per-second clock for timers only (energy countdown), so the board isn't redrawn every second.
    let clock = TickClock()
    private var lastEnergy = -1
    private var lastFrenzy = false
    private func tick() {
        ticks += 1
        clock.second += 1
        let ev = game.update()
        if !ev.isEmpty { play(ev) }
        // the daily gift greets the player once a day, never over another popup or the tutorial
        if ticks % 5 == 2, overlay == nil, !isPreview, tutorial.isDone, game.calendarReady,
           calendarPromptDay != Date().utcDay {
            calendarPromptDay = Date().utcDay
            present(.calendar)
        }
        if ticks % 4 == 0 {
            // r11 heat: the idle life (breathing villagers, shines, wiggling chests) rests after 40 s
            // without a touch and in Reduce Motion / Low Power Mode: nothing redraws while nobody plays
            if Date().timeIntervalSince(lastAction) < 40 && !Calm.on { idleBeat += 1 }
            let pair = Date().timeIntervalSince(lastAction) > 6 ? findPair() : []
            if pair != hintPair { hintPair = pair }
        }
        if !ev.isEmpty || game.state.energy != lastEnergy || game.isFrenzy != lastFrenzy {
            lastEnergy = game.state.energy
            lastFrenzy = game.isFrenzy
            rev += 1
        }
    }

    private var calendarPromptDay = Int.min

    func claimCalendar() {
        if game.claimCalendar() {
            Sound.play(.win); Haptic.success(); bumpHUD("gems"); bumpHUD("energy")
            Track.log("calendar_claim", ["step": game.state.calendarStep])
            rev += 1; save()
        } else { Sound.play(.fail) }
    }

    private var saveGen = 0
    private static let saveQueue = DispatchQueue(label: "huemend.save", qos: .utility)

    /// Coalesces rapid saves (merge streaks) into one write 0.5 s later, encoded off the main thread.
    func save() {
        guard !isPreview else { return }
        saveGen += 1
        let g = saveGen
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self, g == self.saveGen else { return }
            self.saveNow(sync: false)
        }
    }

    /// Immediate save (app going to background).
    func saveNow(sync: Bool = true) {
        guard !isPreview else { return }
        let st = game.state, tut = tutorial, sk = saveKey, tk = tutKey
        let work = {
            if let d = try? st.encoded() { UserDefaults.standard.set(d, forKey: sk) }
            if let d = try? JSONEncoder().encode(tut) { UserDefaults.standard.set(d, forKey: tk) }
        }
        if sync { Self.saveQueue.sync(execute: work) } else { Self.saveQueue.async(execute: work) }
        Cloud.shared.pushSoon(st)
    }

    // MARK: - Actions

    func tap(_ cell: Int) {
        lastAction = Date()
        let piece = game.piece(at: cell)
        if case .generator? = piece {
            // a boost the player can't pay for steps down by itself instead of blocking the tap
            if !game.isFrenzy, game.state.energy >= 1, game.state.energy < game.state.spawnBoost { game.fitBoost() }
            if game.state.energy < max(1, game.state.spawnBoost) && !game.isFrenzy {
                Sound.play(.fail)
                bump(cell)
                if let r = currentOffer([.rescue, .levelAlmost]) { present(.offer(r)) } else { present(.noEnergy) }
                return
            }
            if game.emptyCount == 0 {
                Sound.play(.thud)
                say("plum.boardFull")
                bump(cell)
                return
            }
        }
        // a bubble costs gems: the first tap shows the price, the second buys (r5: no one-tap spending)
        if case .bubble(let it, _)? = piece, armedBubble != cell {
            armedBubble = cell
            bump(cell)
            Sound.play(.click)
            floats.append(FloatText(cell: cell, text: L10n.t("bubble.confirm", Game.bubblePrice(it)), gold: true))
            return
        }
        armedBubble = nil
        guard game.tap(at: cell) else {
            bump(cell)
            // not enough gems for a bubble: the shop, while the bubble keeps floating
            if case .bubble? = piece { Sound.play(.fail); present(.shop) }
            return
        }
        if case .generator? = piece {
            tutorial.generatorTapped()
            bump(cell)
        }
        play(game.events, origin: cell)
        afterAction()
    }

    func move(_ from: Int, _ to: Int) {
        lastAction = Date()
        guard game.move(from: from, to: to) else { Sound.play(.thud, volume: 0.6); return }
        let merged = game.events.contains { if case .merged = $0 { return true }; if case .mergedFive = $0 { return true }; return false }
        if !merged { Sound.play(.hop, pitch: -3, volume: 0.45) }
        play(game.events, origin: from)
        afterAction()
    }

    func deliver(_ order: Order) {
        lastAction = Date()
        // blocking tutorial steps before "give": keep the lesson order
        if !tutorial.isDone, [.intro, .tapGenerator, .tapAgain, .mergeTwo].contains(tutorial.step) {
            Sound.play(.fail, volume: 0.5); return
        }
        let cells = game.matchingCells(for: order)
        guard game.deliver(orderId: order.id) else { return }
        focusCells = []
        // the card is gone after delivery: the thanks line shows as a toast
        if tutorial.isDone { showToast("order.\(order.villager).thanks") }
        Track.log("order_done", ["stars": order.stars, "level": game.state.level])
        for c in cells { fx.append(BoardFX(cell: c, kind: .poof)) }
        if let c = cells.first {
            flights.append(Flight(sprite: "ic_star", from: c, to: .hud("stars"), count: min(6, order.stars + 2)))
            flights.append(Flight(sprite: "ic_coin", from: c, to: .hud("coins"), count: 4))
        }
        Sound.play(.stamp)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { Sound.play(.coin) }
        Haptic.success()
        play(game.events, origin: cells.first ?? 0)
        afterAction()
        // "almost there": point at the next restoration when the stars already cover it
        if let next = game.nextObject, game.state.stars >= next.stars, tutorial.step == .watchWave {
            say("tut.watchWave")
        } else if let next = game.nextObject, game.state.stars >= next.stars, tutorial.isDone, hintedObject != next.id {
            hintedObject = next.id  // once per object, not after every delivery
            say("plum.canRestore")
        } else if game.state.piggyGems >= Shop.piggyMax {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.offerAfterHappyMoment() }
        }
    }

    func restore(_ object: String) {
        lastAction = Date()
        guard let loc = game.currentLocation, game.restore(object: object) else {
            Sound.play(.fail)
            if let r = currentOffer([.chapterAlmost]) { present(.offer(r)) }
            return
        }
        waveLocation = loc.id
        Track.log("restore", ["location": loc.id, "count": game.state.restored.count])
        Sound.play(.fanfare)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { Sound.play(.sparkle) }
        Haptic.success()
        play(game.events, origin: 0)
        let total = loc.objects.count
        let done = loc.objects.filter { game.isRestored(location: loc.id, object: $0.id) }.count
        if Story.clueDue(restored: done, total: total) { present(.chapter(loc.id, finale: false)) }
        afterAction()
        // Rating: ask at a happy moment (3rd restoration = first session, then 12th; Apple throttles it).
        if game.state.restored.count == 3 || game.state.restored.count == 12 { reviewPending = true; if overlay == nil { popupClosed() } }
    }

    /// Golden Valley (round 11): the next object gets its gold for stars and coins.
    @Published var goldenBurst: [OrderReward] = []
    func gild() {
        lastAction = Date()
        guard let t = game.nextGolden, game.gild() else { Sound.play(.fail); return }
        let events = game.events
        var won = t.rewards
        if t.lastInLocation { won += Golden.locationRewards }
        if t.lastInValley { won += Golden.valleyRewards }
        Track.log("gild", ["location": t.location, "count": game.goldenCount])
        Sound.play(.fanfare)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { Sound.play(.sparkle) }
        Haptic.success()
        bumpHUD("energy"); bumpHUD("coins"); bumpHUD("gems")
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { goldenBurst = won }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) { [weak self] in
            guard let self, self.goldenBurst == won else { return }
            withAnimation(.easeOut(duration: 0.3)) { self.goldenBurst = [] }
        }
        if t.lastInValley { showToast("golden.valley.done") } else if t.lastInLocation { showToast("golden.location.done") }
        play(events, origin: 0)
        afterAction()
    }

    func buyExtraBigOrder() {
        if game.buyExtraBigOrder() {
            Sound.play(.coin); bumpHUD("gems"); Haptic.success()
            Track.log("extra_big_order")
            rev += 1; save()
        } else {
            Sound.play(.fail)
            if game.state.gems < game.extraBigOrderPrice { present(.shop) }
        }
    }

    func buyEnergy(_ pack: Int) {
        if game.buyEnergy(pack: pack) {
            Sound.play(.coin); bumpHUD("energy"); overlay = nil; rev += 1; save()
        } else {
            Sound.play(.fail)
        }
    }

    func buyEnergyForCoins() {
        if game.buyEnergyForCoins() {
            Sound.play(.coin); bumpHUD("energy"); bumpHUD("coins"); Haptic.success()
            Track.log("coin_energy")
            rev += 1; save()
        } else { Sound.play(.fail) }
    }

    func adEnergy() {
        Ads.shared.showRewarded { [weak self] ok in
            guard let self, ok else { return }
            Track.log("ad_reward", ["kind": "energy"])
            guard self.game.claimAdEnergy() else { Sound.play(.fail); return }
            self.bumpHUD("energy")
            Sound.play(.coin)
            self.overlay = nil
            self.rev += 1
            self.save()
        }
    }

    func adLevelDouble() {
        Ads.shared.showRewarded { [weak self] ok in
            guard let self, ok else { return }
            Track.log("ad_reward", ["kind": "level_double"])
            self.game.addEnergy(self.game.balance.levelUpEnergy)
            self.bumpHUD("energy"); self.bumpHUD("gems")
            Sound.play(.coin)
            self.overlay = nil
            self.rev += 1
            self.save()
        }
    }

    func cycleBoost() {
        let b = game.cycleBoost()
        Sound.play(.click, pitch: Float(b == 1 ? 0 : b == 2 ? 2 : b == 4 ? 4 : 7))
        Haptic.light()
        if b > 1 { showToast("boost.hint") }
        rev += 1; save()
    }

    func buyFrenzy() {
        if game.buyFrenzy() {
            Sound.play(.win); Haptic.heavy(); bumpHUD("gems")
            play(game.events, origin: 31)
            rev += 1; save()
        } else { Sound.play(.fail) }
    }

    // MARK: - Shop

    /// A verified purchase: the core grants it once per transaction, then gems fly to the HUD.
    func grant(_ productId: String, transaction: String) {
        guard game.grantPurchase(productId, transactionId: transaction) else { return }
        Track.log("purchase_granted", ["product": productId])
        Sound.play(.fanfare)
        Haptic.success()
        let def = Shop.product(productId)
        if (def?.gems ?? 0) > 0 || def == nil {
            flights.append(Flight(sprite: "ic_gem", from: 31, to: .hud("gems"), count: 8))
        }
        if (def?.energy ?? 0) > 0 {
            flights.append(Flight(sprite: "ic_energy", from: 31, to: .hud("energy"), count: 6))
        }
        if (def?.brushes ?? 0) > 0 { bumpHUD("mini"); showToast("toast.brushes") }
        if !(def?.packs.isEmpty ?? true) || (def?.jokers ?? 0) > 0 { bumpHUD("album") }
        play(game.events, origin: 31)
        switch overlay {
        case .shop?, .offer?, .noEnergy?: overlay = nil
        default: break
        }
        rev += 1
        saveNow()   // paid: on disk before StoreKit finishes the transaction
    }

    /// The most fitting offer right now (rescue, almost-level, almost-chapter, starter, piggy), if any.
    func currentOffer(_ allowed: Set<Offer.Reason>) -> Offer.Reason? {
        guard tutorial.isDone, game.state.level >= 4 else { return nil }
        return game.offers().first { allowed.contains($0.reason) && $0.productId.map { Purchases.ids.contains($0) } == true }?.reason
    }

    func markShown(_ r: Offer.Reason) {
        game.markOfferShown(r)
        save()
    }

    private var autoOfferShown = false

    /// After a happy moment: show the starter or full piggy once in a while.
    func offerAfterHappyMoment() {
        // round 11 (bots counted 3–7 paid pop-ups a day): one unasked offer per session, three a day
        let d = UserDefaults.standard, day = Int(Date().timeIntervalSince1970 / 86400)
        let today = d.integer(forKey: "autoOfferDay") == day ? d.integer(forKey: "autoOfferCount") : 0
        guard overlay == nil, !isPreview, !autoOfferShown, today < 3,
              let r = currentOffer([.starter, .piggyFull, .raceAlmost, .albumOneAway, .albumFinal]) else { return }
        autoOfferShown = true
        d.set(day, forKey: "autoOfferDay"); d.set(today + 1, forKey: "autoOfferCount")
        overlay = .offer(r)
    }

    func store(_ cell: Int) {
        if game.store(at: cell) { Sound.play(.hop); rev += 1; save() } else { Sound.play(.fail) }
    }

    func retrieve(_ index: Int) {
        if let cell = game.retrieve(storageIndex: index) { bump(cell); Sound.play(.hop); rev += 1; save() }
    }

    /// Valley decoration for coins.
    func buyDecor(location: Int, kind: Int) {
        if game.buyDecor(location: location, kind: kind) {
            Sound.play(.sparkle); Haptic.rigid(); rev += 1; save()
            Track.log("decor_buy", ["location": location, "kind": kind])
        } else { Sound.play(.fail) }
    }

    // MARK: valley workshops, fountain, wardrobe (coin sinks)
    /// The villager's picture on the order strip: the outfit they wear, the happy face when ready.
    func villagerSprite(_ v: String, ready: Bool) -> String {
        if !ready, let k = state.wearing[v], Art.has("outfit_\(v)_\(k)") { return "outfit_\(v)_\(k)" }
        return "vil_\(v)_\(ready ? "joy" : "master")"
    }
    func upgradeWorkshop(_ v: String) {
        let first = game.workshopLevel(v) == 0
        if game.upgradeWorkshop(v) {
            Sound.play(.sparkle); Haptic.rigid(); rev += 1; save()
            Track.log(first ? "workshop_build" : "workshop_upgrade", ["villager": v, "level": game.workshopLevel(v)])
        } else { Sound.play(.fail) }
    }
    func collectWorkshop(_ v: String) {
        if game.collectWorkshop(v) > 0 { Sound.play(.coin); Haptic.light(); rev += 1; save() }
    }
    func hireCourier() {
        if game.hireCourier() { Sound.play(.sparkle); rev += 1; save(); Track.log("courier_hire", [:]) } else { Sound.play(.fail) }
    }
    func ship(_ i: Int) {
        if game.ship(i) { Sound.play(.win); Haptic.rigid(); rev += 1; save(); Track.log("crate_ship", ["done": state.deliveriesDone]) } else { Sound.play(.fail) }
    }
    func skipDelivery(_ i: Int) {
        if game.skipDelivery(i) { Sound.play(.click); rev += 1; save() } else { Sound.play(.fail) }
    }
    func throwCoins(_ n: Int) {
        let steps = game.throwCoins(n)
        guard state.fountainCoins > 0 else { Sound.play(.fail); return }
        Sound.play(steps.isEmpty ? .coin : .win); Haptic.light(); rev += 1; save()
        for k in steps { Track.log("fountain_step", ["step": k]) }
    }
    func buyOutfit(_ v: String, _ k: Int) {
        if game.buyOutfit(v, k) { Sound.play(.sparkle); Haptic.rigid(); rev += 1; save(); Track.log("outfit_buy", ["villager": v, "k": k]) } else { Sound.play(.fail) }
    }
    func buyPaint(_ c: Int) {
        if game.buyPaint(c) { Sound.play(.coin); rev += 1; save() } else { Sound.play(.fail) }
    }
    func fillRegion(_ id: Int, color c: Int, total: Int) {
        switch game.fillRegion(id, color: c, total: total) {
        case .filled: Sound.play(.pop, pitch: Float(state.paintFilled.count % 8) * 60); Haptic.light(); rev += 1; save()
        case .finished(let gems):
            Sound.play(.fanfare); Haptic.success(); rev += 1; save()
            showToast("studio.done")
            Track.log("painting_done", ["index": state.paintIndex - 1, "gems": gems])
        case .noPaint: Sound.play(.fail); showToast("studio.nopaint")
        case .invalid: break
        }
    }
    func buyFrame(_ p: Int, _ k: Int) {
        if game.buyFrame(p, k) { Sound.play(.sparkle); Haptic.rigid(); rev += 1; save() } else { Sound.play(.fail) }
    }
    func drawLottery() -> OrderReward? {
        guard let r = game.drawLottery() else { Sound.play(.fail); return nil }
        Sound.play(.reveal); Haptic.rigid(); rev += 1; save()
        Track.log("lottery_draw", ["left": game.lotteryLeft])
        return r
    }
    func wear(_ v: String, _ k: Int?) { game.wear(v, k); Sound.play(.click); rev += 1; save() }

    /// Generator workshop level (coins).
    func upgradeGenerator(_ chain: String) {
        if game.upgradeGenerator(chain) {
            Sound.play(.sparkle); Haptic.rigid(); rev += 1; save()
            Track.log("gen_upgrade", ["chain": chain, "level": game.genLevel(chain)])
        } else { Sound.play(.fail) }
    }

    func buyStorageSlot() {
        if game.buyStorageSlot() { Sound.play(.coin); rev += 1; save() } else { Sound.play(.fail) }
    }

    /// Last sale, undoable for a few seconds.
    @Published var lastSold: (cell: Int, item: Item)?
    func sell(_ cell: Int) {
        guard let it = game.piece(at: cell)?.item else { return }
        _ = game.sell(at: cell)
        Sound.play(.coin); bumpHUD("coins")
        lastSold = (cell, it)
        rev += 1; save()
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            if self?.lastSold?.cell == cell && self?.lastSold?.item == it { self?.lastSold = nil }
        }
    }
    func undoSell() {
        guard let s = lastSold else { return }
        // the cell may be taken by now: put it back on the nearest empty cell instead
        let cell = game.state.cells[s.cell] == nil ? s.cell : (game.nearestEmpty(to: s.cell) ?? -1)
        if cell >= 0, game.unsell(at: cell, item: s.item) { bump(cell); Sound.play(.hop); bumpHUD("coins"); rev += 1; save() }
        else { Sound.play(.fail) }
        lastSold = nil
    }

    /// Opens the daily chest; returns what it paid (for the reveal). Empty = nothing to claim.
    @discardableResult
    func claimDaily() -> [RewardBurst.Item] {
        let before = game.state
        guard game.claimQuestChest() else { Sound.play(.fail); return [] }
        Sound.play(.fanfare); Haptic.success()
        bumpHUD("gems"); bumpHUD("energy")
        Track.log("daily_chest", ["streak": game.state.questStreak])
        play(game.events)
        rev += 1; save()
        // numbers are read from the state itself, so the card can never promise more than was paid
        let after = game.state
        let streak = min(7, after.questStreak)
        var won: [RewardBurst.Item] = []
        if after.energy > before.energy { won.append(.init(icon: "ic_energy", text: "+\(after.energy - before.energy)")) }
        if after.gems > before.gems { won.append(.init(icon: "ic_gem", text: "+\(after.gems - before.gems)")) }
        if after.brushes > before.brushes { won.append(.init(icon: "brush_1", text: "+\(after.brushes - before.brushes)")) }
        // the pieces follow Daily.swift (chest from day 3, gift on day 7, a card pack every day)
        if streak >= 3 { won.append(.init(icon: "chest_energy_\(streak >= 7 ? 1 : 0)", text: "×1")) }
        if streak == 7 { won.append(.init(icon: "gift_3", text: "×1")) }
        won.append(.init(icon: "pack_\(streak >= 5 ? 1 : 0)", text: "×1"))
        return won
    }

    /// Prizes of a closed pop-up fly from the middle of the board to their counters; the numbers tick up.
    func flyToHUD(energy: Bool, coins: Bool, gems: Bool) {
        if energy { flights.append(Flight(sprite: "ic_energy", from: 31, to: .hud("energy"), count: 5)); bumpHUD("energy") }
        if coins { flights.append(Flight(sprite: "ic_coin", from: 31, to: .hud("coins"), count: 5)); bumpHUD("coins") }
        if gems { flights.append(Flight(sprite: "ic_gem", from: 31, to: .hud("gems"), count: 5)); bumpHUD("gems") }
        if energy || coins || gems { Sound.play(.coin) }
    }

    private var pendingMini: [GameEvent] = []
    private var hintedObject: String?

    /// One play of this week's mini-game. The rewards are already in the state; their effects
    /// (sounds, toasts, HUD bumps) wait for `finishMini()` so they land when the animation does.
    func playMini(bet: Int) -> GameEvent? {
        let g = game.currentMiniGame
        let ok: Bool
        switch g {
        case .wheel: ok = game.spinWheel(bet: bet) != nil
        case .drip: ok = game.dropPaint(bet: bet) != nil
        case .trail: ok = game.rollDice(bet: bet)
        }
        guard ok else { Sound.play(.fail); return nil }
        pendingMini = game.events
        Track.log("minigame", ["game": g.rawValue, "bet": bet])
        rev += 1; save()
        return game.events.first {
            switch $0 { case .wheelSpun, .paintDropped, .diceRolled: return true; default: return false }
        }
    }

    /// Safe to call twice (closing the popup mid-play lands the rewards at once).
    func finishMini() {
        guard !pendingMini.isEmpty else { return }
        let ev = pendingMini
        pendingMini = []
        Sound.play(.coin)
        let won = ev.compactMap { e -> Prize? in
            switch e {
            case .wheelSpun(let i, _): return Wheel.sectors[i].prize
            case .paintDropped(_, let slot, _): return Drip.slots[slot]
            case .diceRolled(_, _, _, let cell): return Trail.cells[cell]
            default: return nil
            }
        }
        if won.isEmpty || won.contains(where: { if case .energy = $0 { return true }; return false }) { bumpHUD("energy") }
        if won.isEmpty || won.contains(where: { if case .gems = $0 { return true }; return false }) { bumpHUD("gems") }
        if won.isEmpty || won.contains(where: { if case .coins = $0 { return true }; return false }) { bumpHUD("coins") }
        play(ev)
        rev += 1
    }

    func openPack(_ k: PackKind) -> [CardDrop] {
        let drops = game.openPack(k)
        guard !drops.isEmpty else { Sound.play(.fail); return [] }
        Sound.play(.pack); Haptic.light()
        Track.log("pack_open", ["kind": k.rawValue])
        let ev = game.events
        // set and album rewards land after the cards have turned
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6 + 0.28 * Double(drops.count)) { [weak self] in
            self?.play(ev); self?.bumpHUD("energy"); self?.bumpHUD("gems")
        }
        rev += 1; save()
        return drops
    }

    func openTreasurePack() -> [CardDrop] {
        let drops = game.openTreasurePack()
        guard !drops.isEmpty else { Sound.play(.fail); return [] }
        Sound.play(.pack); Haptic.rigid()
        Track.log("pack_open", ["kind": "treasure"])
        let ev = game.events
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6 + 0.35 * Double(drops.count)) { [weak self] in
            self?.play(ev); self?.bumpHUD("energy"); self?.bumpHUD("gems")
        }
        rev += 1; save()
        return drops
    }

    func useJoker(_ id: String) -> Bool {
        guard game.useJoker(card: id) else { Sound.play(.fail); return false }
        play(game.events); rev += 1; save()
        return true
    }

    func buyPackWithDupes(_ k: PackKind) {
        if game.buyPackWithDupes(k) { Sound.play(.coin); rev += 1; save() } else { Sound.play(.fail) }
    }

    func claimLadder() {
        if game.claimLadderFree() { Sound.play(.win); bumpHUD("gems"); bumpHUD("energy"); rev += 1; save() } else { Sound.play(.fail) }
    }

    func claimOnePlus() {
        if game.claimOnePlusFree() { Sound.play(.win); bumpHUD("gems"); bumpHUD("energy"); rev += 1; save() } else { Sound.play(.fail) }
    }

    func claimChain(_ id: String) {
        if game.claimChainReward(id) { Sound.play(.win); bumpHUD("gems"); rev += 1; save() }
    }

    func finishTutorialStepIfSoft() {
        tutorial.skipSoftStep()
        plumLine = tutorialLine
        save()
    }

    private func afterAction() {
        let changed = tutorial.observe(game.events)
        if changed != nil {
            plumLine = tutorialLine
            Track.log("tutorial_step", ["step": "\(tutorial.step)"])
            if tutorial.isDone {
                Track.log("tutorial_complete")
                if !Autoplay.on { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { Consent.askTrackingOnce() } }
            }
        }
        var avail: Set<FeatureIntro> = [.ice, .boxes, .combo, .visitors, .storage, .pinata]
        if game.state.cells.contains(where: { if case .bubble? = $0 { return true }; return false }) { avail.insert(.bubble) }
        if (game.catalog.locations.firstIndex { $0.id == game.currentLocation?.id } ?? 0) >= 1 { avail.insert(.colors) }
        avail.insert(.dailyTasks)
        if Game.miniGamesLive && game.state.level >= MiniGames.minLevel { avail.insert(.miniGame) }
        if game.state.race != nil { avail.insert(.race) }
        if game.state.level >= MiniGames.albumLevel { avail.insert(.album) }
        if plumLine == nil || plumLine == tutorialLine,
           let f = tutorial.nextFeatureIntro(level: max(game.state.level, avail.contains(.colors) ? 6 : 0), available: avail) {
            plumLine = f.line
        }
        if !hintPair.isEmpty { hintPair = [] }
        rev += 1
        save()
    }

    /// Cells the tutorial points at (the rest of the board dims).
    var tutorialFocus: [Int] {
        guard !tutorial.isDone else { return [] }
        let cells = game.state.cells
        switch tutorial.step {
        case .tapGenerator, .tapAgain:
            if let i = cells.firstIndex(where: { if case .generator? = $0 { return true }; return false }) { return [i] }
            return []
        case .mergeTwo:
            return findPair()
        default:
            return []
        }
    }

    var tutorialLine: String? {
        tutorial.isDone ? nil : tutorial.step.line
    }

    @Published var toast: String?
    private var armedBubble: Int?

    func showToast(_ key: String) {
        toast = key
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            if self?.toast == key { self?.toast = nil }
        }
    }

    func say(_ key: String) {
        plumLine = key
    }

    // MARK: - Events -> effects

    private func play(_ events: [GameEvent], origin: Int = -1) {
        for e in events {
            switch e {
            case .spawned(let cell, let item):
                if origin < 0 {
                    // the breeze (no source cell): the item pops in place with a puff, not from a locked box
                    fx.append(BoardFX(cell: cell, kind: .ring)); bump(cell)
                    Sound.play(.hop, pitch: 4, volume: 0.4)
                } else {
                    flights.append(Flight(sprite: Art.itemName(item), from: origin, to: .cell(cell), count: 1))
                    hidden.insert(cell)
                    Sound.play(.hop, pitch: 2, volume: 0.7)
                }
            case .giftDropped(let cell, let tier):
                flights.append(Flight(sprite: "gift_\(tier)", from: origin < 0 ? cell : origin, to: .cell(cell), count: 1))
                hidden.insert(cell)
                Sound.play(.sparkle)
            case .merged(let cell, let result):
                mergeFX(cell, big: result.tier >= 5, tier: result.tier, item: result)
                streakStep(cell)
            case .mergedFive(let cells, let result):
                // stagger: each landing pops a little later and a little higher
                for (i, c) in cells.enumerated() {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.07 * Double(i)) { [weak self] in
                        self?.mergeFX(c, big: true, tier: result.tier + i, item: result)
                    }
                }
                floats.append(FloatText(cell: cells[0], text: L10n.t("fx.five"), gold: true))
            case .lucky(let cell, _):
                mergeFX(cell, big: true)
                fx.append(BoardFX(cell: cell, kind: .lucky))
                floats.append(FloatText(cell: cell, text: L10n.t("fx.lucky"), gold: true))
                Sound.play(.win, volume: 0.8)
                Haptic.heavy()
            case .generatorMerged(let cell, _), .giftMerged(let cell, _), .chestMerged(let cell, _, _):
                mergeFX(cell, big: true)
            case .upgraded(let cell):
                mergeFX(cell, big: true)
            case .giftOpened(let cell, let items), .pinataBurst(let cell, let items):
                fx.append(BoardFX(cell: cell, kind: .burst(big: true)))
                for c in items {
                    if let p = game.piece(at: c), let n = Art.pieceName(p) {
                        flights.append(Flight(sprite: n, from: cell, to: .cell(c), count: 1))
                        hidden.insert(c)
                    }
                }
                Sound.play(.pack)
                Haptic.heavy()
            case .discovered(let item):
                if item.tier >= 2 {
                    floats.append(FloatText(cell: origin < 0 ? 31 : origin, text: L10n.t("fx.new"), gold: true))
                }
            case .fogThinned(let cell, _):
                fx.append(BoardFX(cell: cell, kind: .poof)); bump(cell)
                Sound.play(.crumble, volume: 0.7)
            case .fogCleared(let cell):
                fx.append(BoardFX(cell: cell, kind: .poof)); bump(cell)
                Sound.play(.sparkle, volume: 0.6)   // r5: the 2.4 s bell on every ice cell was tiring
            case .pinataHit(let cell, _):
                bump(cell); Sound.play(.thud)
            case .pinataArrived(let cell), .visitorArrived(let cell):
                bump(cell); fx.append(BoardFX(cell: cell, kind: .ring)); Sound.play(.sparkle)
            case .visitorFed(let cell, let gems, _):
                fx.append(BoardFX(cell: cell, kind: .burst(big: true)))
                flights.append(Flight(sprite: "ic_gem", from: cell, to: .hud("gems"), count: min(5, gems)))
                Sound.play(.coin)
            case .visitorLeft(let cell):
                fx.append(BoardFX(cell: cell, kind: .poof))
            case .comboChanged(let v):
                comboSteps = Int(v * 12)
            case .frenzyStarted:
                floats.append(FloatText(cell: origin < 0 ? 31 : origin, text: L10n.t("fx.frenzy"), gold: true))
                Sound.play(.win)
                Sound.playEventMusic(seconds: game.balance.frenzyDuration)
                Haptic.heavy()
            case .colorBonus:
                floats.append(FloatText(cell: origin < 0 ? 31 : origin, text: "x2", gold: true))
            case .levelUp(let lvl):
                Track.log("level_up", ["level": lvl])
                if lvl >= 3 && tutorial.isDone && !Autoplay.on {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { Notifs.askOnce() }
                }
                present(.levelUp(lvl))
                Sound.play(.fanfare)
            case .chainUnlocked(let id):
                if tutorial.isDone { present(.chain(id)) }
            case .winterStarted:
                bumpHUD("winter")
                if tutorial.isDone { present(.winter) }
                Sound.play(.win)
            case .winterStep(let k):
                bumpHUD("winter")
                showToast("winter.step")
                Sound.play(.win); Haptic.success()
                Track.log("winter_step", ["step": k])
            case .marathonStarted:
                bumpHUD("marathon")
            case .marathonStep:
                bumpHUD("marathon")
                Sound.play(.win)
                Haptic.success()
            case .bubbleAppeared(let cell, _):
                bump(cell)
                Sound.play(.sparkle, volume: 0.6)
            case .bubbleBought(let cell, _):
                fx.append(BoardFX(cell: cell, kind: .burst(big: false)))
                bump(cell)
                Sound.play(.pack)
            case .bubblePopped(let cell):
                fx.append(BoardFX(cell: cell, kind: .burst(big: false)))
                Sound.play(.hop, pitch: -3, volume: 0.5)
            case .chestOpened(let cell, let kind, let amount):
                fx.append(BoardFX(cell: cell, kind: .burst(big: true)))
                let (sprite, hud) = kind == .energy ? ("ic_energy", "energy") : kind == .gems ? ("ic_gem", "gems") : ("ic_coin", "coins")
                flights.append(Flight(sprite: sprite, from: cell, to: .hud(hud), count: 5))
                floats.append(FloatText(cell: cell, text: "+\(amount)", gold: true))
                Sound.play(.pack)
            case .packReceived:
                bumpHUD("album")
                if overlay == nil { showToast("toast.pack") }
            case .questDone:
                showToast("daily.done")
                Sound.play(.sparkle)
                bumpHUD("daily")
            case .setCompleted:
                showToast("album.done")
                Sound.play(.win); Haptic.success()
            case .albumCompleted:
                Sound.play(.win); Haptic.heavy()
            case .jackpot:
                showToast("mg.jackpot")
                Sound.play(.win); Haptic.heavy()
            case .lapCompleted:
                showToast("mg.lap")
                Sound.play(.win)
            case .playMilestone:
                Sound.play(.win)
                bumpHUD("mini")
            case .raceStarted:
                showToast("race.started")
                Sound.play(.sparkle)
                bumpHUD("race")
            case .raceStep(let step, let chest):
                bumpHUD("race")
                if chest != nil {
                    present(.raceChest(step))
                    Sound.play(.win)
                    Haptic.heavy()
                } else {
                    Sound.play(.sparkle, volume: 0.5)   // r5: race steps were silent
                }
            case .locationCompleted(let id):
                Sound.setLocation(game.state.locationIndex)
                heldLocation = id
                present(.chapter(id, finale: true))
                Sound.play(.fanfare)
            default:
                break
            }
        }
        trimFX()
    }

    private func mergeFX(_ cell: Int, big: Bool, tier: Int = 1, item: Item? = nil) {
        // a splash of the item's own paint under the stars: every merge is a burst of colour
        fx.append(BoardFX(cell: cell, kind: .paint(Art.splash(item), big: big)))
        fx.append(BoardFX(cell: cell, kind: .burst(big: big)))
        bump(cell)
        // higher tiers ring higher, and the combo lifts it more: the "one more" feel
        let pitch = Float(min(9, tier - 1 + comboSteps / 2))
        Sound.play(.pop, pitch: pitch)
        if tier >= 8 {
            // top of a chain: a second, golden burst, a shine and a hard tap
            fx.append(BoardFX(cell: cell, kind: .lucky))
            Sound.play(tier >= 9 ? .win : .sparkle, volume: 0.9)
            Haptic.rigid()
        } else {
            big ? Haptic.heavy() : Haptic.light()
        }
    }

    func bump(_ cell: Int) { pops[cell, default: 0] += 1 }
    func bumpHUD(_ key: String) { hudBump[key, default: 0] += 1 }

    func landed(_ flight: Flight) {
        flights.removeAll { $0.id == flight.id }
        switch flight.to {
        case .cell(let c):
            hidden.remove(c)
            bump(c)
        case .hud(let k):
            bumpHUD(k)
            // one tick per coin in the flight, each a step higher
            for i in 0..<min(3, max(1, flight.count)) {   // r5: 3 at most per flight
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05 * Double(i)) {
                    Sound.play(.tick, pitch: Float(2 + i), volume: 0.45)
                }
            }
        }
    }

    func fxDone(_ id: UUID) { fx.removeAll { $0.id == id } }
    func floatDone(_ id: UUID) { floats.removeAll { $0.id == id } }

    private func trimFX() {
        if fx.count > 24 { fx.removeFirst(fx.count - 24) }
        if flights.count > 24 {
            for f in flights.prefix(flights.count - 24) { if case .cell(let c) = f.to { hidden.remove(c) } }
            flights.removeFirst(flights.count - 24)
        }
        if floats.count > 6 { floats.removeFirst(floats.count - 6) }
    }

    /// A pair of same items the player could merge now (idle hint).
    func findPair() -> [Int] {
        var seen: [String: Int] = [:]
        for (i, p) in game.state.cells.enumerated() {
            guard case .item(let it)? = p, it.tier < 9 else { continue }
            let k = it.key
            if let j = seen[k] { return [j, i] }
            seen[k] = i
        }
        return []
    }

    private func askReview() {
        guard !isPreview, !Autoplay.on else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
                SKStoreReviewController.requestReview(in: scene)
            }
        }
    }
}

final class TickClock: ObservableObject {
    @Published var second = 0
}

enum Haptic {
    static var on: Bool { !UserDefaults.standard.bool(forKey: "opt.hapticsOff") }
    // r5 perf: three prepared generators instead of a new one per tap
    private static let lightGen = UIImpactFeedbackGenerator(style: .light)
    private static let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private static let rigidGen = UIImpactFeedbackGenerator(style: .rigid)
    private static let notifyGen = UINotificationFeedbackGenerator()
    static func light() { guard on else { return }; lightGen.impactOccurred(); lightGen.prepare() }
    static func heavy() { guard on else { return }; heavyGen.impactOccurred(); heavyGen.prepare() }
    static func rigid() { guard on else { return }; rigidGen.impactOccurred(); rigidGen.prepare() }
    static func success() { guard on else { return }; notifyGen.notificationOccurred(.success); notifyGen.prepare() }
}
