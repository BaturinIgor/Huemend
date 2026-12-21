//
//  HUD.swift
//  Top counters (level, energy, coins, gems) and the order strip with villager portraits.
//

import SwiftUI
import HueCore

struct HUDFramesKey: PreferenceKey {
    static var defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

extension View {
    func hudAnchor(_ key: String) -> some View {
        background(GeometryReader { g in
            Color.clear.preference(key: HUDFramesKey.self, value: [key: g.frame(in: .named("root"))])
        })
    }
}

struct TopBar: View {
    @ObservedObject var store: GameStore
    let width: CGFloat

    var body: some View {
        let s = store.state
        let pill = min(132, (width - 16 - 62) / 3)
        HStack(spacing: 4) {
            // r7: settings moved from the dock to the avatar (UX review)
            Button { Sound.play(.click); store.present(.settings) } label: {
                LevelBadge(level: s.level, xp: s.xp, need: store.game.balance.xpToNext(level: s.level))
                    .frame(width: 56, height: 56)
            }
            .buttonStyle(Squish())
            .hudAnchor("level")
            .accessibilityLabel(L10n.t("settings.title"))
            Spacer(minLength: 0)
            EnergyCounter(store: store, clock: store.clock)
                .frame(width: pill)
                .overlay(alignment: .trailing) { PlusBadge() }
                .hudAnchor("energy")
                .onTapGesture { store.present(.noEnergy) }
            Counter(icon: "hud_coin", value: L10n.num(s.coins), sub: nil, bump: store.hudBump["coins"] ?? 0)
                .frame(width: pill)
                .overlay(alignment: .trailing) { PlusBadge() }
                .hudAnchor("coins")
                .onTapGesture { Sound.play(.click); store.present(.shop) }
            Counter(icon: "hud_gem", value: L10n.num(s.gems), sub: nil, bump: store.hudBump["gems"] ?? 0)
                .frame(width: pill)
                .overlay(alignment: .trailing) { PlusBadge() }
                .hudAnchor("gems")
                .onTapGesture { Sound.play(.click); store.present(.shop) }
        }
        .padding(.horizontal, 8)
    }

}

/// The genre's "+" on a currency pill: tap opens the shop.
struct PlusBadge: View {
    var body: some View {
        Outlined(text: "+", size: 15)
            .frame(width: 20, height: 20)
            .background(Stretch("btn_green", corner: 0.45))
            .offset(x: 1)
            .allowsHitTesting(false)
    }
}

/// The only HUD piece that changes every second: it observes the small clock, not the whole game.
struct EnergyCounter: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock

    var body: some View {
        Counter(icon: "hud_energy", value: "\(store.state.energy)", sub: energyTimer, bump: store.hudBump["energy"] ?? 0)
    }

    private var energyTimer: String? {
        _ = clock.second
        guard store.state.energy < store.game.balance.energyMax, let t = store.game.nextEnergyIn, t <= 3600 else { return nil }
        let s = Int(t.rounded(.up))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct LevelBadge: View {
    let level: Int
    let xp: Int
    let need: Int
    var body: some View {
        ZStack {
            Sprite("hud_avatar")
            Circle().trim(from: 0, to: CGFloat(min(1, Double(xp) / Double(max(1, need)))))
                .stroke(Color(red: 0.55, green: 0.85, blue: 0.4), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(9)
            Outlined(text: "\(level)", size: 20)
        }
    }
}

/// A counter pill from the HUD art: icon is part of the art, number on top. Bounces when it changes.
struct Counter: View {
    static func aspect(_ icon: String) -> CGFloat {
        guard let i = Art.ui(icon), i.size.height > 0 else { return 3.4 }
        return i.size.width / i.size.height
    }
    let icon: String
    let value: String
    let sub: String?
    let bump: Int
    @State private var scale: CGFloat = 1

    var body: some View {
        ZStack(alignment: .leading) {
            Sprite(icon)
            VStack(spacing: -2) {
                // r5: numbers roll to the new value instead of snapping
                Text(value).font(Theme.font(20)).foregroundColor(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                    .animation(.easeOut(duration: 0.35), value: value)
                if let sub { Text(sub).font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.7)).lineLimit(1) }
            }
            .frame(maxWidth: .infinity)
            .padding(.leading, 26)
            .padding(.trailing, 10)
        }
        // the text box is exactly the plaque art: numbers never run past its end cap (iPad, long numbers)
        .aspectRatio(Self.aspect(icon), contentMode: .fit)
        .frame(maxHeight: 40)
        .environment(\.layoutDirection, .leftToRight)
        .scaleEffect(scale)
        .onChange(of: bump) { _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { scale = 1.22 }
            DispatchQueue.main.async { withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) { scale = 1 } }
        }
    }
}

/// Orders (Igor, Dec 21): a scrolling strip of fixed-size cards: villager on the left, wanted items and
/// ALL rewards in a row on the right. Nothing jumps. r7 (3 reviewers): orders only, events live in the dock.
struct OrderStrip: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    let height: CGFloat

    static func cardWidth(_ width: CGFloat) -> CGFloat {
        width > 600 ? 236 : max(150, min(178, (width - 24) / 2.2))
    }

    var body: some View {
        let orders = store.state.orders
        let w = Self.cardWidth(width)
        Group {
            // ImageRenderer (CI screenshots) draws ScrollView content blank: plain row there, same layout
            if RootView.forcedInsets != nil {
                row(orders, w).frame(width: width, alignment: .leading).clipped()
            } else {
                ScrollView(.horizontal, showsIndicators: false) { row(orders, w) }
            }
        }
        .frame(width: width, height: height)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func row(_ orders: [Order], _ w: CGFloat) -> some View {
        HStack(spacing: 6) {
            ForEach(orders) { o in
                OrderCard(store: store, order: o, width: w, height: height - 8)
                    .zIndex(store.orderLine?.order == o.id ? 1 : 0)
                    // a delivered card hops up and away, the new one drops in with a bounce
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .scale(scale: 0.6)).combined(with: .opacity),
                        removal: .offset(y: -30).combined(with: .scale(scale: 1.1)).combined(with: .opacity)))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .animation(.spring(response: 0.45, dampingFraction: 0.6), value: orders.map(\.id))
    }
}

/// Every feature button the player has unlocked, most urgent first (a gift waiting beats a timer).
@MainActor
enum FeatureList {
    enum Tile: Hashable { case boost, daily, calendar, marathon, ladder, race, mini, album, lucky }

    static func available(_ store: GameStore) -> [Tile] {
        let g = store.game, s = store.state
        let done = store.tutorial.isDone
        var ready: [Tile] = [], rest: [Tile] = []
        func add(_ t: Tile, _ on: Bool, _ hot: Bool = false) { if on { if hot { ready.append(t) } else { rest.append(t) } } }
        add(.calendar, done && s.level >= Game.calendarLevel, g.calendarReady)
        add(.daily, done, g.canClaimQuestChest)
        add(.boost, g.boostOptions.count > 1)
        add(.race, done && s.race != nil)
        add(.marathon, done && g.isMarathon && g.marathonNext != nil)
        add(.album, done && (s.level >= MiniGames.albumLevel || s.packs.values.contains { $0 > 0 }))
        // paid: never before the chapter-1 finale (r5 rule)
        add(.ladder, done && g.isLadderOpen && s.locationIndex >= 1)
        add(.mini, done && Game.miniGamesLive && s.level >= MiniGames.minLevel)
        add(.lucky, (s.luckyBoostUntil ?? .distantPast) > Date())
        return ready + rest
    }

    @ViewBuilder static func view(_ t: Tile, _ store: GameStore) -> some View {
        switch t {
        case .boost: BoostButton(store: store)
        case .daily: DailyButton(store: store)
        case .calendar: CalendarButton(store: store)
        case .marathon: MarathonButton(store: store)
        case .ladder: LadderButton(store: store)
        case .race: RaceButton(store: store)
        case .mini: MiniButton(store: store)
        case .album: AlbumButton(store: store)
        case .lucky: LuckyBadge(store: store, clock: store.clock)
        }
    }
}

/// The dock between the valley button and the basket: the 3 most urgent features, then "More".
struct EventDock: View {
    @ObservedObject var store: GameStore
    @Binding var showTray: Bool

    var body: some View {
        let all = FeatureList.available(store)
        let shown = all.count > 4 ? Array(all.prefix(3)) : all
        let more = all.count - shown.count
        HStack(spacing: 4) {
            ForEach(shown, id: \.self) { t in
                FeatureList.view(t, store)
                    .scaleEffect(1.2)
                    .frame(width: 50, height: 58)
            }
            if more > 0 {
                Button { Sound.play(.click); showTray.toggle() } label: {
                    Outlined(text: showTray ? "×" : "•••", size: 16)
                        .frame(width: 44, height: 44)
                        .background(Stretch("btn_round_ring"))
                        .overlay(alignment: .bottom) { Outlined(text: "+\(more)", size: 12).offset(y: 6) }
                }
                .buttonStyle(Squish())
                .frame(width: 50, height: 58)
                .accessibilityLabel(L10n.t("daily.title"))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// "More": the remaining features on one panel above the dock; any tap closes it.
struct FeatureTray: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    let close: () -> Void

    var body: some View {
        let all = Array(FeatureList.available(store).dropFirst(3))
        let perRow = max(1, Int((width - 16) / 60))
        let rows = stride(from: 0, to: all.count, by: perRow).map { Array(all[$0..<min($0 + perRow, all.count)]) }
        VStack(spacing: 14) {
            ForEach(rows, id: \.self) { r in
                HStack(spacing: 10) {
                    ForEach(r, id: \.self) { t in
                        FeatureList.view(t, store)
                            .scaleEffect(1.2)
                            .frame(width: 50, height: 52)
                            .simultaneousGesture(TapGesture().onEnded { close() })
                    }
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 12)
        .background(Stretch("panel_paper", corner: 0.25))
        .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// Calendar of daily gifts: a red dot while today's gift waits.
struct CalendarButton: View {
    @ObservedObject var store: GameStore
    var body: some View {
        Button { Sound.play(.click); store.present(.calendar) } label: {
            ZStack(alignment: .topTrailing) {
                Sprite("ic_gift").frame(width: 26, height: 26)
                    .frame(width: 36, height: 36)
                    .background(Stretch("btn_round_ring"))
                if store.game.calendarReady {
                    Sprite("badge_dot").frame(width: 14, height: 14)
                        .scaleEffect(store.idleBeat % 2 == 0 ? 1.25 : 0.9)
                        .animation(.spring(response: 0.4, dampingFraction: 0.4), value: store.idleBeat)
                        .offset(x: 3, y: -3)
                }
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(L10n.t("cal.title"))
    }
}

/// Gift path (ladder): its art in a round button, step N/8 under it.
struct LadderButton: View {
    @ObservedObject var store: GameStore
    var body: some View {
        Button { Sound.play(.click); store.present(.ladder) } label: {
            Sprite("ladder_header").aspectRatio(contentMode: .fill)
                .frame(width: 30, height: 30).clipShape(Circle())
                .frame(width: 36, height: 36)
                .background(Stretch("btn_round_ring"))
                .overlay(alignment: .bottom) {
                    Outlined(text: "\(min(store.state.ladderStep, Game.ladderSteps))/\(Game.ladderSteps)", size: 12).offset(y: 6)
                }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(L10n.t("ladder.title"))
    }
}

/// Lucky hour bought in the starter pack: visible, with time left.
struct LuckyBadge: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    var body: some View {
        let _ = clock.second
        let left = max(0, Int((store.state.luckyBoostUntil ?? .distantPast).timeIntervalSinceNow))
        Sprite("ic_hourglass").frame(width: 24, height: 24)
            .frame(width: 36, height: 36)
            .background(Stretch("btn_green", corner: 0.4))
            .overlay(alignment: .bottom) {
                Outlined(text: left >= 3600 ? "\(left / 3600)h" : "\(left / 60 + 1)m", size: 12).offset(y: 6)
            }
            .accessibilityLabel(L10n.t("fx.lucky"))
    }
}

struct OrderCard: View {
    @ObservedObject var store: GameStore
    let order: Order
    let width: CGFloat
    let height: CGFloat
    @State private var pulse = false

    /// One reward on the card: icon, amount, optional tint (the bonus colour).
    struct Entry: Hashable { let icon: String; let text: String?; let tint: Int? }

    /// Everything this order pays, in a fixed order: stars, coins, extras, the big-of-day gift, ×2 colour.
    static func entries(_ o: Order) -> [Entry] {
        var e: [Entry] = [Entry(icon: "ic_star", text: "+\(o.stars)", tint: nil)]
        if o.coins > 0 { e.append(Entry(icon: "ic_coin", text: "+\(o.coins)", tint: nil)) }
        for r in o.rewards { e.append(Entry(icon: icon(r), text: amount(r).map { "+\($0)" }, tint: nil)) }
        if o.bigOfDay { e.append(Entry(icon: "ic_gift", text: nil, tint: nil)) }
        if let c = o.bonusColor {
            e.append(Entry(icon: "ic_potion", text: "×2", tint: PaintColor.allCases.firstIndex(of: c)))
        }
        return e
    }

    static func tintColor(_ i: Int?) -> Color {
        guard let i, i < PaintColor.allCases.count else { return .white }
        switch PaintColor.allCases[i] {
        case .red: return .red
        case .yellow: return .yellow
        case .blue: return .blue
        case .orange: return .orange
        case .green: return .green
        case .purple: return .purple
        }
    }

    var body: some View {
        let ready = store.game.canDeliver(order)
        let missing = store.game.missing(for: order)
        let almost = !ready && missing.count == 1 && order.needs.count > 1
        let inner = height - 8
        // Igor (Dec 21): the order itself at the bottom; above it the villager on the left and the
        // list of rewards on the right of the villager. Fixed size, nothing jumps.
        let topH = floor(inner * 0.56)
        let bubbleH = inner - topH
        let bustW = floor(topH * 0.95)
        let listW = width - bustW - 12
        let itemIcon = floor(min(bubbleH - 6, (width - 20) / 3))
        VStack(spacing: 2) {
            HStack(alignment: .top, spacing: 4) {
                Sprite("vil_\(order.villager)_\(ready ? "joy" : "master")")
                    .frame(width: topH / 0.62 * 0.85, height: topH / 0.62)
                    .frame(width: bustW, height: topH, alignment: .top)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .scaleEffect(pulse ? 1.05 : 1, anchor: .bottom)
                rewardList(listW, topH)
            }
            .frame(width: width - 8, height: topH, alignment: .leading)
            HStack(spacing: 2) {
                ForEach(Array(order.needs.enumerated()), id: \.offset) { _, it in
                    ZStack(alignment: .bottomTrailing) {
                        Sprite(Art.itemName(it)).frame(width: itemIcon, height: itemIcon)
                        if !missing.contains(it) {
                            Sprite("order_check").frame(width: itemIcon * 0.5, height: itemIcon * 0.5).offset(x: 3, y: 3)
                        }
                    }
                }
            }
            .frame(width: width - 8, height: bubbleH)
            .background(
                Stretch("order_bubble", corner: 0.3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(ready ? Color(red: 0.4, green: 0.8, blue: 0.3) : (almost ? Color.orange : .clear), lineWidth: 3)
                    )
            )
            .overlay {
                if ready {
                    Button { store.deliver(order) } label: {
                        Outlined(text: L10n.t("btn.give"), size: 14)
                            .padding(.horizontal, 14).padding(.vertical, 5)
                            .background(Stretch("btn_green"))
                    }
                    .buttonStyle(Squish())
                    .scaleEffect(pulse ? 1.08 : 0.96)
                    .onAppear { withAnimation(.easeInOut(duration: 0.7).repeatCount(6, autoreverses: true)) { pulse = true } }
                }
            }
        }
        .padding(4)
        .frame(width: width, height: height)
        .contentShape(Rectangle())
        .onTapGesture { store.focusOrder(order) }
        .accessibilityAddTraits(.isButton)
    }

    /// Every reward as a small list right of the villager: two columns, fixed slots, "+N" if more.
    private func rewardList(_ w: CGFloat, _ h: CGFloat) -> some View {
        let all = Self.entries(order)
        let rows = max(1, Int((h - 6) / 15))
        let cap = rows * 2
        let shown = all.count > cap ? Array(all.prefix(cap - 1)) : all
        let hidden = all.count - shown.count
        let colW = (w - 4) / 2
        let cells: [Entry?] = shown.map { $0 } + (hidden > 0 ? [nil] : [])
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(0..<rows, id: \.self) { r in
                HStack(spacing: 4) {
                    ForEach(0..<2, id: \.self) { c in
                        let k = r * 2 + c
                        Group {
                            if k < cells.count {
                                if let e = cells[k] {
                                    HStack(spacing: 1) {
                                        Sprite(e.icon).frame(width: 14, height: 14)
                                            .colorMultiply(e.tint == nil ? .white : Self.tintColor(e.tint))
                                        if let t = e.text {
                                            Text(t).font(Theme.font(12)).foregroundColor(Theme.ink)
                                                .lineLimit(1).minimumScaleFactor(0.7)
                                        }
                                    }
                                } else {
                                    Text("+\(hidden)").font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.7))
                                }
                            }
                        }
                        .frame(width: colW, height: 15, alignment: .leading)
                    }
                }
            }
        }
        .padding(.horizontal, 4).padding(.vertical, 3)
        .frame(width: w, height: h, alignment: .topLeading)
        .background(Stretch("panel_paper", corner: 0.3))
    }

    static func icon(_ r: OrderReward) -> String {
        switch r {
        case .energy: return "ic_energy"
        case .gems: return "ic_gem"
        case .brushes: return "brush_1"
        case .chest(let k, let t): return "chest_\(k.rawValue)_\(t)"
        case .gift(let t): return "gift_\(t)"
        case .pack(let p): return "pack_\(PackKind.allCases.firstIndex(of: p) ?? 0)"
        case .rainbow: return "rainbow_drop"
        }
    }

    static func amount(_ r: OrderReward) -> Int? {
        switch r {
        case .energy(let n), .gems(let n), .brushes(let n): return n
        default: return nil
        }
    }

}


/// Combo meter: fills with quick merges; full = Rainbow Frenzy (free taps for 20 s).
/// At 75 %+ it offers to start the Frenzy right now for gems: the peak "one more" moment.
struct ComboBar: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    let width: CGFloat

    var body: some View {
        let frenzy = store.game.isFrenzy
        let left = max(0, Int((store.state.frenzyUntil ?? .distantPast).timeIntervalSinceNow.rounded(.up)))
        let fill = frenzy ? Double(left) / 20.0 : store.state.combo
        let tease = !frenzy && store.state.combo >= 0.75 && store.state.gems >= Shop.frenzyGems && store.tutorial.isDone
        // r7 (Igor): the feature buttons moved to the start of the order strip; this row is only the meter
        let barW = max(40, width - 24 - (tease ? 92 : 0))
        HStack(spacing: 8) {
            ZStack(alignment: .leading) {
                Stretch("hud_bar", corner: 0.45)
                    // r7: an empty rail looked broken: it shows once there is something to fill
                    .opacity(frenzy || fill > 0.01 || store.state.level < 4 ? 1 : 0)
                Stretch("hud_bar_rainbow", corner: 0.45)
                    .frame(width: max(18, barW * CGFloat(min(1, max(0, fill)))))
                    .opacity(fill > 0.01 ? 1 : 0)
                    .animation(.spring(response: 0.35, dampingFraction: 0.7), value: fill)
                if !frenzy && fill < 0.05 && store.state.level < 4 {
                    // empty meter: say what it is
                    Outlined(text: L10n.t("fx.combo"), size: 12, minScale: 0.55)
                        .opacity(0.85)
                        .frame(maxWidth: .infinity)
                }
                if frenzy {
                    Outlined(text: L10n.t("fx.frenzy") + "  \(left)", size: 13, minScale: 0.55)
                        .frame(maxWidth: .infinity)
                        .scaleEffect(clock.second % 2 == 0 ? 1.06 : 1)
                        .animation(.easeInOut(duration: 0.5), value: clock.second)
                }
            }
            .frame(width: barW, height: 20)
            if tease {
                Button { store.buyFrenzy() } label: {
                    HStack(spacing: 3) {
                        Sprite("ic_gem").frame(width: 16, height: 16)
                        Outlined(text: "\(Shop.frenzyGems)", size: 14)
                    }
                    .frame(width: 84, height: 26)
                    .background(Stretch("btn_purple"))
                }
                .buttonStyle(Squish())
                .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: width, height: 26)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// Daily tasks: progress "2/3" on the button, a pulsing dot once the chest can be opened.
struct DailyButton: View {
    @ObservedObject var store: GameStore
    @State private var bounce: CGFloat = 1

    var body: some View {
        let q = store.state.quests
        let done = q.filter(\.done).count
        let ready = store.game.canClaimQuestChest
        Button { Sound.play(.click); store.present(.daily) } label: {
            ZStack(alignment: .topTrailing) {
                Sprite("ic_daily").frame(width: 26, height: 26)
                    .frame(width: 36, height: 36)
                    .background(Stretch("btn_round_ring"))
                    .overlay(alignment: .bottom) {
                        if !store.state.questChestClaimed && !q.isEmpty {
                            Outlined(text: "\(done)/\(q.count)", size: 12).offset(y: 6)
                        }
                    }
                if ready {
                    Sprite("badge_dot").frame(width: 14, height: 14)
                        .scaleEffect(store.idleBeat % 2 == 0 ? 1.25 : 0.9)
                        .animation(.spring(response: 0.4, dampingFraction: 0.4), value: store.idleBeat)
                        .offset(x: 3, y: -3)
                }
            }
        }
        .buttonStyle(Squish())
        .scaleEffect(bounce)
        .onChange(of: store.hudBump["daily"] ?? 0) { _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { bounce = 1.35 }
            DispatchQueue.main.async { withAnimation(.spring(response: 0.35, dampingFraction: 0.35)) { bounce = 1 } }
        }
        .hudAnchor("daily")
        .accessibilityLabel(L10n.t("daily.title"))
    }
}
