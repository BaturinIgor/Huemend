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
            LevelBadge(level: s.level, xp: s.xp, need: store.game.balance.xpToNext(level: s.level))
                .frame(width: 56, height: 56)
                .hudAnchor("level")
            Spacer(minLength: 0)
            EnergyCounter(store: store, clock: store.clock)
                .frame(width: pill)
                .hudAnchor("energy")
                .onTapGesture { store.present(.noEnergy) }
            Counter(icon: "hud_coin", value: L10n.num(s.coins), sub: nil, bump: store.hudBump["coins"] ?? 0)
                .frame(width: pill)
                .hudAnchor("coins")
                .onTapGesture { Sound.play(.click); store.present(.shop) }
            Counter(icon: "hud_gem", value: L10n.num(s.gems), sub: nil, bump: store.hudBump["gems"] ?? 0)
                .frame(width: pill)
                .hudAnchor("gems")
                .onTapGesture { Sound.play(.click); store.present(.shop) }
        }
        .padding(.horizontal, 8)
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

/// Reports where the feature tiles end inside the strip, to show the "back to start" button.
struct StripStartKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

/// Orders (Igor, Dec 21): one scrolling strip. It starts with the feature tiles (calendar, marathon,
/// gift path, race, boost, daily tasks...), then the villagers' orders. Every card has the same size:
/// villager on the left, wanted items and ALL rewards in a row on the right. Nothing jumps.
struct OrderStrip: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    let height: CGFloat
    @State private var atStart = true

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
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) { row(orders, w) }
                        .coordinateSpace(name: "strip")
                        .onPreferenceChange(StripStartKey.self) { x in
                            let v = x > 24
                            if v != atStart { atStart = v }
                        }
                        .overlay(alignment: .leading) {
                            if !atStart && FeatureTiles.available(store).count > 0 {
                                Button {
                                    Sound.play(.click)
                                    withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { proxy.scrollTo("features", anchor: .leading) }
                                } label: {
                                    Outlined(text: "‹", size: 24)
                                        .frame(width: 30, height: 44)
                                        .background(Stretch("btn_purple", corner: 0.4))
                                        .overlay(alignment: .topTrailing) {
                                            if FeatureTiles.anyReady(store) {
                                                Sprite("badge_dot").frame(width: 13, height: 13).offset(x: 4, y: -4)
                                            }
                                        }
                                }
                                .buttonStyle(Squish())
                                .padding(.leading, 2)
                                .transition(.opacity)
                                .accessibilityLabel(L10n.t("daily.title"))
                            }
                        }
                        .animation(.easeInOut(duration: 0.2), value: atStart)
                }
            }
        }
        .frame(width: width, height: height)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func row(_ orders: [Order], _ w: CGFloat) -> some View {
        HStack(spacing: 6) {
            if !FeatureTiles.available(store).isEmpty {
                FeatureTiles(store: store, height: height - 8)
                    .id("features")
                    .background(GeometryReader { g in
                        Color.clear.preference(key: StripStartKey.self, value: g.frame(in: .named("strip")).maxX)
                    })
            }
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

/// The feature tiles at the start of the strip: round buttons in two rows on one panel.
struct FeatureTiles: View {
    enum Tile: Hashable { case boost, daily, calendar, marathon, ladder, race, mini, album, lucky }
    @ObservedObject var store: GameStore
    let height: CGFloat

    static func available(_ store: GameStore) -> [Tile] {
        let g = store.game, s = store.state
        let done = store.tutorial.isDone
        var t: [Tile] = []
        if g.boostOptions.count > 1 { t.append(.boost) }
        if done { t.append(.daily) }
        if done && s.level >= Game.calendarLevel { t.append(.calendar) }
        if done && g.isMarathon && g.marathonNext != nil { t.append(.marathon) }
        // paid: never before the chapter-1 finale (r5 rule)
        if done && g.isLadderOpen && s.locationIndex >= 1 { t.append(.ladder) }
        if done && s.race != nil { t.append(.race) }
        if done && Game.miniGamesLive && s.level >= MiniGames.minLevel { t.append(.mini) }
        if done && (s.level >= MiniGames.albumLevel || s.packs.values.contains { $0 > 0 }) { t.append(.album) }
        if (s.luckyBoostUntil ?? .distantPast) > Date() { t.append(.lucky) }
        return t
    }

    static func anyReady(_ store: GameStore) -> Bool {
        store.game.calendarReady || store.game.canClaimQuestChest
    }

    var body: some View {
        let tiles = Self.available(store)
        let cols = stride(from: 0, to: tiles.count, by: 2).map { Array(tiles[$0..<min($0 + 2, tiles.count)]) }
        HStack(spacing: 6) {
            ForEach(cols, id: \.self) { col in
                VStack(spacing: 0) {
                    ForEach(col, id: \.self) { t in
                        tile(t).frame(width: 54, height: (height - 8) / 2, alignment: .top)
                    }
                    if col.count == 1 { Spacer(minLength: 0) }
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 4)
        .frame(height: height, alignment: .top)
        .background(Stretch("order_bubble", corner: 0.3))
    }

    @ViewBuilder private func tile(_ t: Tile) -> some View {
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
        let bustW = floor(inner * 0.74)
        let rest = width - bustW - 14
        // three fixed item slots: a card never changes size, whatever it asks for
        let itemIcon = floor(min(inner * 0.5, (rest - 4) / 3))
        HStack(spacing: 4) {
            Sprite("vil_\(order.villager)_\(ready ? "joy" : "master")")
                .frame(width: inner / 0.62 * 0.85, height: inner / 0.62)
                .frame(width: bustW, height: inner, alignment: .top)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .scaleEffect(pulse ? 1.05 : 1, anchor: .bottom)
            VStack(spacing: 3) {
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
                .frame(width: rest, height: itemIcon)
                rewardRow(rest)
            }
            .frame(width: rest)
        }
        .padding(4)
        .frame(width: width, height: height)
        .background(
            Stretch("order_bubble", corner: 0.3)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(ready ? Color(red: 0.4, green: 0.8, blue: 0.3) : (almost ? Color.orange : .clear), lineWidth: 3)
                )
        )
        .overlay(alignment: .bottomTrailing) {
            if ready {
                Button { store.deliver(order) } label: {
                    Outlined(text: L10n.t("btn.give"), size: 14)
                        .padding(.horizontal, 12).padding(.vertical, 5)
                        .background(Stretch("btn_green"))
                }
                .buttonStyle(Squish())
                .scaleEffect(pulse ? 1.08 : 0.96)
                .padding(.trailing, 4).padding(.bottom, 2)
                .onAppear { withAnimation(.easeInOut(duration: 0.7).repeatCount(6, autoreverses: true)) { pulse = true } }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { store.focusOrder(order) }
        .accessibilityAddTraits(.isButton)
    }

    /// All rewards in one row of fixed slots; what does not fit becomes "+N" (the tap shows them all).
    private func rewardRow(_ w: CGFloat) -> some View {
        let all = Self.entries(order)
        let room = max(2, Int(w / 40))
        let shown = all.count > room ? Array(all.prefix(room - 1)) : all
        let hidden = all.count - shown.count
        return HStack(spacing: 2) {
            ForEach(shown, id: \.self) { e in
                HStack(spacing: 0) {
                    Sprite(e.icon).frame(width: 15, height: 15)
                        .colorMultiply(e.tint == nil ? .white : Self.tintColor(e.tint))
                    if let t = e.text {
                        Text(t).font(Theme.font(12)).foregroundColor(Theme.ink).fixedSize()
                    }
                }
            }
            if hidden > 0 {
                Text("+\(hidden)").font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.7)).fixedSize()
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(width: w, height: 18)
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
                Stretch("hud_bar_rainbow", corner: 0.45)
                    .frame(width: max(18, barW * CGFloat(min(1, max(0, fill)))))
                    .opacity(fill > 0.01 ? 1 : 0)
                    .animation(.spring(response: 0.35, dampingFraction: 0.7), value: fill)
                if !frenzy && fill < 0.05 {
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
