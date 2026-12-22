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
                .hudAnchor("energy")
                .onTapGesture { store.present(.noEnergy) }
            Counter(icon: "hud_coin", value: L10n.num(s.coins, shortFrom: 1000), sub: nil, bump: store.hudBump["coins"] ?? 0, plus: true, narrow: pill < 96)
                .frame(width: pill)
                .hudAnchor("coins")
                .onTapGesture { Sound.play(.click); store.present(.shop) }
            Counter(icon: "hud_gem", value: L10n.num(s.gems, shortFrom: 1000), sub: nil, bump: store.hudBump["gems"] ?? 0, plus: true, narrow: pill < 96)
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
        Counter(icon: "hud_energy", value: "\(store.state.energy)", sub: energyTimer, bump: store.hudBump["energy"] ?? 0, plus: true)
    }

    private var energyTimer: String? {
        _ = clock.second
        guard store.state.energy < store.game.energyCap, let t = store.game.nextEnergyIn, t <= 3600 else { return nil }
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
    var plus = false
    /// Narrow phones (SE): the digits get a little more of the plaque.
    var narrow = false
    @State private var scale: CGFloat = 1

    var body: some View {
        ZStack(alignment: .leading) {
            Sprite(icon)
            VStack(spacing: -2) {
                // r5: numbers roll to the new value instead of snapping
                Text(value).font(Theme.num(value.count >= 5 ? 14 : 17))   // r12: "31.5K" ran over the icon and the plus
                   .foregroundColor(Theme.ink).lineLimit(1).minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                    .animation(.easeOut(duration: 0.35), value: value)
                if let sub { Text(sub).font(Theme.num(10)).foregroundColor(Theme.ink.opacity(0.7)).lineLimit(1) }
            }
            .frame(maxWidth: .infinity)
            .padding(.leading, narrow ? 27 : 33)
            .padding(.trailing, plus ? (narrow ? 19 : 22) : 10)
            if plus {
                // the genre's "+": a neat round green button inside the plaque's end, never over the digits
                Text("+").font(.system(size: 15, weight: .heavy, design: .rounded)).foregroundColor(.white)
                    .frame(width: 18, height: 18)
                    .background(Circle().fill(Color(red: 0.36, green: 0.74, blue: 0.27)))
                    .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 1.5))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 3)
            }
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
    /// The strip's size on screen.
    let width: CGFloat
    let height: CGFloat
    /// iPad draws the same strip bigger: the layout is made for `width / scale` and blown up.
    var scale: CGFloat = 1

    @State private var showTray = false

    static func cardWidth(_ width: CGFloat) -> CGFloat {
        // three villagers side by side like the genre (a fourth peeks in on wide screens)
        min(150, floor((width - 16 - 12) / 3))
    }

    var body: some View {
        inner(width: width / scale, height: height / scale)
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: width, height: height, alignment: .topLeading)
    }

    private func inner(width: CGFloat, height: CGFloat) -> some View {
        let orders = store.state.orders
        let w = Self.cardWidth(width)
        let s = min(1.1, (height - 4) / ButtonBlock.naturalH)
        let bw = ButtonBlock.cellW * s
        return HStack(spacing: 0) {
            // Igor (Dec 21): valley and basket pinned on the left; the events block scrolls in front of the orders
            ButtonBlock(store: store, showTray: $showTray, pinned: true)
                .frame(width: ButtonBlock.cellW, height: ButtonBlock.cellH * 2)
                .scaleEffect(s, anchor: .topLeading)
                .frame(width: bw, height: ButtonBlock.cellH * 2 * s, alignment: .topLeading)
                .padding(.leading, 4)
                .frame(maxHeight: .infinity, alignment: .center)
                .zIndex(2)
            Group {
                // ImageRenderer (CI screenshots) draws ScrollView content blank: plain row there, same layout
                if RootView.forcedInsets != nil {
                    row(orders, w, height, window: width - bw - 4).frame(width: width - bw - 4, alignment: .leading).clipped()
                } else {
                    ScrollView(.horizontal, showsIndicators: false) { row(orders, w, height, window: width - bw - 4) }
                }
            }
            .frame(width: width - bw - 4, height: height)
            .coordinateSpace(name: "orderStrip")
            // r11: a ticket that does not fit melts into the scene instead of being cut by the screen edge:
            // it reads as "scroll for more"
            .mask(
                HStack(spacing: 0) {
                    Color.black
                    LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 30)
                }
            )
        }
        .frame(width: width, height: height)
        .overlay(alignment: .topLeading) {
            if showTray {
                FeatureTray(store: store, width: min(width, 420) - bw - 16) { showTray = false }
                    .fixedSize()
                    .offset(x: bw + 8, y: 4)
                    .transition(.scale(scale: 0.8, anchor: .leading).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: showTray)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func row(_ orders: [Order], _ w: CGFloat, _ height: CGFloat, window: CGFloat) -> some View {
        let s = min(1.1, (height - 4) / ButtonBlock.naturalH)
        // where the first card starts in the flat (screenshot) row: padding + the scrolling button block
        let lead: CGFloat = 8 + (FeatureList.available(store).isEmpty ? 0 : ButtonBlock.naturalW * s + 6)
        return HStack(spacing: 6) {
            if !FeatureList.available(store).isEmpty {
                ButtonBlock(store: store, showTray: $showTray, pinned: false)
                    .frame(width: ButtonBlock.naturalW, height: ButtonBlock.naturalH)
                    .scaleEffect(s, anchor: .topLeading)
                    .frame(width: ButtonBlock.naturalW * s, height: ButtonBlock.naturalH * s, alignment: .topLeading)
                    .frame(height: height - 8)
            }
            ForEach(Array(orders.enumerated()), id: \.element.id) { i, o in
                // r11: a card that is only partly in view keeps its villager and ticket but drops the
                // reward pills until it is scrolled in (half a pill at the screen edge read as a glitch)
                GatedOrderCard(store: store, order: o, width: w, height: height - 8, window: window,
                               flatFits: lead + CGFloat(i) * (w + 6) + w <= window + 2)
                    .zIndex(store.orderLine?.order == o.id ? 1 : 0)
                    // a delivered card hops up and away, the new one drops in with a bounce
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .scale(scale: 0.6)).combined(with: .opacity),
                        removal: .offset(y: -30).combined(with: .scale(scale: 1.1)).combined(with: .opacity)))
            }
            if store.game.extraBigOrderAvailable {
                // round 11 gem sink: one more big order today, the price is on the button
                Button { store.buyExtraBigOrder() } label: {
                    VStack(spacing: 6) {
                        Sprite("ic_gift").frame(width: 44, height: 44)
                        Text(L10n.t("bigorder.extra"))
                            .font(Theme.font(12)).foregroundColor(Theme.ink)
                            .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7)
                        HStack(spacing: 3) {
                            Sprite("ic_gem").frame(width: 16, height: 16)
                            Outlined(text: "\(store.game.extraBigOrderPrice)", size: 15)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Stretch(store.state.gems >= store.game.extraBigOrderPrice ? "btn_blue" : "btn_grey"))
                    }
                    .padding(8)
                    .frame(width: w * 0.8)
                    .background(Stretch("panel_paper"))
                }
                .buttonStyle(Squish())
                .frame(height: height - 8, alignment: .bottom)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .animation(.spring(response: 0.45, dampingFraction: 0.6), value: orders.map(\.id))
    }
}

/// An order card that knows whether it is wholly inside the strip's window (see `OrderCard.pillsOn`).
struct GatedOrderCard: View {
    @ObservedObject var store: GameStore
    let order: Order
    let width: CGFloat
    let height: CGFloat
    let window: CGFloat
    /// Screenshots can't measure (no scroll view there): the answer comes from the row's arithmetic.
    let flatFits: Bool
    @State private var fits = true

    private struct MaxX: PreferenceKey {
        static var defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
    }

    var body: some View {
        OrderCard(store: store, order: order, width: width, height: height,
                  pillsOn: RootView.forcedInsets != nil ? flatFits : fits)
            .background(GeometryReader { g in
                Color.clear.preference(key: MaxX.self, value: g.frame(in: .named("orderStrip")).maxX)
            })
            .onPreferenceChange(MaxX.self) { x in
                let f = x <= window + 6
                if f != fits { fits = f }
            }
    }
}

/// Every feature button the player has unlocked, most urgent first (a gift waiting beats a timer).
@MainActor
enum FeatureList {
    enum Tile: Hashable { case boost, daily, calendar, winter, workshops, fountain, wardrobe, studio, lottery, marathon, ladder, race, mini, album, lucky }

    static func available(_ store: GameStore) -> [Tile] {
        let g = store.game, s = store.state
        let done = store.tutorial.isDone
        var ready: [Tile] = [], rest: [Tile] = []
        func add(_ t: Tile, _ on: Bool, _ hot: Bool = false) { if on { if hot { ready.append(t) } else { rest.append(t) } } }
        add(.calendar, done && s.level >= Game.calendarLevel, g.calendarReady)
        add(.winter, done && g.isWinter, false)
        add(.daily, done, g.canClaimQuestChest)
        add(.boost, g.boostOptions.count > 1)
        add(.race, done && s.race != nil)
        add(.marathon, done && g.isMarathon && g.marathonNext != nil)
        add(.album, done && (s.level >= MiniGames.albumLevel || s.packs.values.contains { $0 > 0 }))
        // paid: never before the chapter-1 finale (r5 rule)
        add(.ladder, done && g.isLadderOpen && s.locationIndex >= 1)
        add(.mini, done && Game.miniGamesLive && s.level >= MiniGames.minLevel)
        add(.workshops, done && g.workshopsOpen, Workshops.order.contains { g.workshopReady($0) > 0 } || s.deliveries.indices.contains { g.canShip($0) })
        add(.fountain, done && g.fountainOpen && g.fountainNext != nil)
        add(.wardrobe, done && g.wardrobeOpen)
        add(.studio, done && g.studioOpen)
        add(.lottery, done && g.lotteryOpen, g.lotteryLeft == Lottery.dailyTickets)
        add(.lucky, (s.luckyBoostUntil ?? .distantPast) > Date())
        return ready + rest
    }

    /// Something to collect behind this tile (drives the dot on «•••»).
    static func isReady(_ t: Tile, _ store: GameStore) -> Bool {
        switch t {
        case .calendar: return store.game.calendarReady
        case .daily: return store.game.canClaimQuestChest
        case .workshops:
            let g = store.game
            return Workshops.order.contains { g.workshopReady($0) > 0 } || g.state.deliveries.indices.contains { g.canShip($0) }
        default: return false
        }
    }

    /// Every button in the row has one look (Igor, Dec 21): a round 44 pt button with one icon,
    /// one short dark label under it, a red dot when something can be collected.
    @ViewBuilder static func view(_ t: Tile, _ store: GameStore) -> some View {
        let g = store.game, s = store.state
        switch t {
        case .boost:
            FeatureIcon(store: store, icon: "icon_boost", label: "×\(s.spawnBoost)", gold: s.spawnBoost > 1,
                        a11y: "boost.hint") { store.cycleBoost() }
        case .daily:
            let q = s.quests
            FeatureIcon(store: store, icon: "ic_daily",
                        label: s.questChestClaimed || q.isEmpty ? nil : "\(q.filter(\.done).count)/\(q.count)",
                        dot: g.canClaimQuestChest, bumpKey: "daily", a11y: "daily.title") { store.present(.daily) }
        case .calendar:
            FeatureIcon(store: store, icon: "ic_gift", label: nil, dot: g.calendarReady, a11y: "cal.title") { store.present(.calendar) }
        case .winter:
            let next = g.winterNext.map { Winter.steps[$0] }
            FeatureIcon(store: store, icon: "ev_winter_tree",
                        label: next.map { "\(min(s.winterLights, $0))/\($0)" } ?? "✓",
                        bumpKey: "winter", a11y: "winter.title") { store.present(.winter) }
        case .marathon:
            let next = g.marathonNext.map { g.balance.marathonSteps[$0] }
            FeatureIcon(store: store, icon: "chest_energy_1",
                        label: next.map { "\(min(s.marathonSpent, $0))/\($0)" },
                        bumpKey: "marathon", a11y: "marathon.title") { store.present(.marathon) }
        case .ladder:
            FeatureIcon(store: store, icon: "ladder_header", fill: true,
                        label: "\(min(s.ladderStep, Game.ladderSteps))/\(Game.ladderSteps)", a11y: "ladder.title") { store.present(.ladder) }
        case .race:
            let next = g.raceNextChest
            FeatureIcon(store: store, icon: next.map { "race_chest_\($0.chest.rawValue)" } ?? "race_chest_3_open",
                        label: g.isGoldenHour ? "×2" : next.map { "\(Int($0.progress * 100))%" }, gold: g.isGoldenHour,
                        bumpKey: "race", a11y: "race.title") { store.present(.race) }
        case .mini:
            FeatureIcon(store: store, icon: "brush_1", label: "\(s.brushes)", dot: s.brushes > 0,
                        bumpKey: "mini", a11y: "mg.\(g.currentMiniGame.rawValue)") { store.present(.miniGame) }
        case .album:
            let packs = s.packs.values.reduce(0, +)
            FeatureIcon(store: store, icon: "ui_album", label: packs > 0 ? "\(packs)" : nil, dot: packs > 0,
                        bumpKey: "album", a11y: "album.title") { store.present(.album(nil)) }
        case .workshops:
            FeatureIcon(store: store, icon: "workshop_willow_\(max(0, g.workshopLevel("willow") - 1))",
                        dot: isReady(.workshops, store), a11y: "ws.title") { store.present(.workshops) }
        case .fountain:
            FeatureIcon(store: store, icon: "fountain_\(g.fountainStage)",
                        label: g.fountainNext.map { "\(L10n.num(s.fountainCoins, shortFrom: 1000))/\(L10n.num(Fountain.steps[$0], shortFrom: 1000))" },
                        a11y: "fountain.title") { store.present(.fountain) }
        case .wardrobe:
            FeatureIcon(store: store, icon: "outfit_willow_1", a11y: "wardrobe.title") { store.present(.wardrobe) }
        case .studio:
            FeatureIcon(store: store, icon: "paint_jar_\(s.paintIndex % Studio.colors)", label: g.studioAllDone ? "✓" : "\(s.paintIndex + 1)/\(Studio.paintings)",
                        a11y: "studio.title") { store.present(.studio) }
        case .lottery:
            FeatureIcon(store: store, icon: "lottery_jar", label: "\(g.lotteryLeft)", a11y: "lottery.title") { store.present(.lottery) }
        case .lucky:
            LuckyIcon(store: store, clock: store.clock)
        }
    }
}

/// The one look of every round button on the main screen.
struct FeatureIcon: View {
    @ObservedObject var store: GameStore
    let icon: String
    var fill = false
    var label: String?
    var dot = false
    var gold = false
    var bumpKey: String?
    var a11y: String
    let action: () -> Void
    @State private var bounce: CGFloat = 1

    static let size: CGFloat = 44

    var body: some View {
        Button { Sound.play(.click); action() } label: {
            ZStack(alignment: .topTrailing) {
                Group {
                    if fill {
                        Sprite(icon).aspectRatio(contentMode: .fill).frame(width: 34, height: 34).clipShape(Circle())
                    } else {
                        Sprite(icon).frame(width: 30, height: 30)
                    }
                }
                .frame(width: Self.size, height: Self.size)
                .background(Stretch(gold ? "btn_purple" : "btn_round_ring", corner: 0.5))
                .overlay(alignment: .bottom) {
                    if let label {
                        PillLabel(text: label).offset(y: 9)
                    }
                }
                if dot {
                    Sprite("badge_dot").frame(width: 14, height: 14)
                        .scaleEffect(store.idleBeat % 2 == 0 ? 1.2 : 0.9)
                        .animation(.spring(response: 0.4, dampingFraction: 0.4), value: store.idleBeat)
                        .offset(x: 3, y: -3)
                }
            }
            .frame(width: Self.size + 6, height: Self.size + 12, alignment: .top)
        }
        .buttonStyle(Squish())
        .scaleEffect(bounce)
        .onChange(of: bumpKey.map { store.hudBump[$0] ?? 0 } ?? 0) { _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { bounce = 1.35 }
            DispatchQueue.main.async { withAnimation(.spring(response: 0.35, dampingFraction: 0.35)) { bounce = 1 } }
        }
        .modifier(OptionalAnchor(key: bumpKey))
        .accessibilityLabel(L10n.t(a11y))
    }
}

struct OptionalAnchor: ViewModifier {
    let key: String?
    func body(content: Content) -> some View {
        if let key { content.hudAnchor(key) } else { content }
    }
}

/// The small dark see-through label used under buttons and as reward pills.
struct PillLabel: View {
    let text: String
    var body: some View {
        Text(text).font(Theme.num(12)).foregroundColor(.white)
            .lineLimit(1).minimumScaleFactor(0.7)
            .padding(.horizontal, 5)
            .frame(minWidth: 30, maxWidth: 52)
            .frame(height: 16)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.45)))
    }
}

struct LuckyIcon: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    var body: some View {
        let _ = clock.second
        let left = max(0, Int((store.state.luckyBoostUntil ?? .distantPast).timeIntervalSinceNow))
        FeatureIcon(store: store, icon: "ic_hourglass", label: left >= 3600 ? "\(left / 3600)h" : "\(left / 60 + 1)m",
                    gold: true, a11y: "fx.lucky") { }
    }
}

/// The dock between the valley button and the basket: the 3 most urgent features, then "More".
/// Valley, up to 4 event buttons and the basket in 2 columns × 3 rows (Igor, Dec 21).
struct ButtonBlock: View {
    @ObservedObject var store: GameStore
    @Binding var showTray: Bool
    /// true: valley + basket (pinned column); false: the event buttons (scroll with the orders).
    var pinned = false
    static let cellW = FeatureIcon.size + 6
    static let cellH = FeatureIcon.size + 14
    static let naturalW = cellW * 2 + 2
    static let naturalH = cellH * 3

    var body: some View {
        let loc = store.game.currentLocation?.id ?? "square"
        let canRestore = (store.game.nextObject?.stars ?? Int.max) <= store.state.stars
        let all = FeatureList.available(store)
        let shown = all.count > 6 ? Array(all.prefix(5)) : all
        let more = all.count - shown.count
        let cols = pinned ? [GridItem(.fixed(Self.cellW), spacing: 0)]
            : [GridItem(.fixed(Self.cellW), spacing: 2), GridItem(.fixed(Self.cellW), spacing: 2)]
        LazyVGrid(columns: cols, spacing: 0) {
          if pinned {
            // the build goal on the main screen (r8): the next object to repair and stars toward it
            let locDef = store.game.catalog.location(loc)
            let nextIdx = store.game.nextObject.flatMap { n in locDef?.objects.firstIndex { $0.id == n.id } }
            let need = store.game.nextObject?.stars
            // round 11: after the eighth location the goal is the next object to gild
            let gold = store.game.nextGolden
            FeatureIcon(store: store, icon: gold.map { "obj_\($0.location)_\($0.objectIndex)_fixed" } ?? nextIdx.map { "obj_\(loc)_\($0)_broken" } ?? "obj_\(loc)_0_fixed",
                        label: (gold?.stars ?? need).map { "\(L10n.num(min(store.state.stars, $0)))/\(L10n.num($0))" } ?? L10n.num(store.state.stars),
                        dot: canRestore || store.game.canGild,
                        a11y: "loc.\(loc)") {
                withAnimation(.easeInOut(duration: 0.35)) { store.screen = .valley }
            }
            .hudAnchor("stars_btn")
            .frame(height: Self.cellH, alignment: .top)
            FeatureIcon(store: store, icon: "storage_basket", label: "\(store.state.storage.count)/\(store.state.storageSize)",
                        a11y: "storage.title") { store.present(.storage) }
            .frame(height: Self.cellH, alignment: .top)
          } else {
            ForEach(shown, id: \.self) { t in
                FeatureList.view(t, store).frame(height: Self.cellH, alignment: .top)
            }
            if more > 0 {
                Button { Sound.play(.click); showTray.toggle() } label: {
                    Outlined(text: showTray ? "×" : "•••", size: 16)
                        .frame(width: FeatureIcon.size, height: FeatureIcon.size)
                        .background(Stretch("btn_round_ring", corner: 0.5))
                        .overlay(alignment: .topTrailing) {
                            if all.dropFirst(5).contains(where: { FeatureList.isReady($0, store) }) {
                                Sprite("badge_dot").frame(width: 14, height: 14).offset(x: 3, y: -3)
                            }
                        }
                        .frame(width: FeatureIcon.size + 6, height: Self.cellH, alignment: .top)
                }
                .buttonStyle(Squish())
                .accessibilityLabel(L10n.t("daily.title"))
            }
          }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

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
            }
            if more > 0 {
                Button { Sound.play(.click); showTray.toggle() } label: {
                    Outlined(text: showTray ? "×" : "•••", size: 16)
                        .frame(width: FeatureIcon.size, height: FeatureIcon.size)
                        .background(Stretch("btn_round_ring", corner: 0.5))
                        .overlay(alignment: .bottom) { PillLabel(text: "+\(more)").offset(y: 9) }
                        .frame(width: FeatureIcon.size + 6, height: FeatureIcon.size + 12, alignment: .top)
                }
                .buttonStyle(Squish())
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
    /// Off while the card is only partly in view: half a pill at the screen edge reads as a glitch.
    var pillsOn = true
    @State private var pulse = false

    /// One reward on the card: icon, amount, optional tint (the bonus colour).
    struct Entry: Hashable {
        let icon: String; let text: String?; let tint: Int?
        /// event / rare rewards get a gold rim and a running shine (Merge Restyle's wave)
        var special = false
    }

    /// Everything this order pays, in a fixed order: stars, coins, extras, the big-of-day gift, ×2 colour.
    static func entries(_ o: Order) -> [Entry] {
        var e: [Entry] = [Entry(icon: "ic_star", text: "+\(o.stars)", tint: nil)]
        if o.coins > 0 { e.append(Entry(icon: "ic_coin", text: "+\(o.coins)", tint: nil)) }
        for r in o.rewards {
            let special: Bool
            switch r { case .energy, .gems: special = false; default: special = true }
            e.append(Entry(icon: icon(r), text: amount(r).map { "+\($0)" }, tint: nil, special: special))
        }
        if o.bigOfDay { e.append(Entry(icon: "ic_gift", text: nil, tint: nil, special: true)) }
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
        // Igor (Dec 21), Merge Restyle layout: a big villager standing in the scene (no card), a column
        // of dark reward pills to the right of the villager, the order ticket with the items below.
        let ticketH = floor(min(inner * 0.36, 52))
        let topH = inner - ticketH
        let itemIcon = floor(min(ticketH - 12, (width - 30) / 3))
        let breathe = (store.idleBeat + order.id) % 2 == 0
        // the villager stands IN the ticket (Igor: "pressed to the order"): the ticket overlaps the waist
        VStack(spacing: -10) {
            ZStack(alignment: .topTrailing) {
                // r8: the sprite never gets wider than its slot, so only the waist (under the ticket) is cut
                // Igor (Dec 21): no gap: the villager's waist goes straight into the ticket
                let sh = min(topH / 0.68, width * 0.74 / 0.85)
                Sprite(store.villagerSprite(order.villager, ready: ready))
                    .frame(width: sh * 0.85, height: sh)
                    .offset(y: sh * 0.3)
                    .frame(width: width * 0.78, height: topH + 10, alignment: .bottom)
                    .clipped()
                    // idle life: a slow breath and sway on the shared beat, a hop when the order is ready
                    .scaleEffect(x: 1, y: breathe ? 1.025 : 1, anchor: .bottom)
                    .rotationEffect(.degrees(breathe ? -1.2 : 1.2), anchor: .bottom)
                    .animation(.easeInOut(duration: 1.6), value: breathe)
                    .offset(y: pulse ? -4 : 0)
                    .scaleEffect(pulse ? 1.04 : 1, anchor: .bottom)
                    .frame(width: width, height: topH + 10, alignment: .bottomLeading)
                if store.game.isQuick(order) {
                    // Igor's ribbon with the paper plane (Dec 22) marks the quick order
                    // it sits on the ticket's top left corner, like a tag tied to the order
                    Sprite("badge_quick").frame(width: width * 0.4, height: width * 0.16)
                        .rotationEffect(.degrees(-8))
                        .frame(width: width, height: topH + 10, alignment: .bottomLeading)
                        .offset(x: -2, y: -4)
                        .zIndex(2)
                        .allowsHitTesting(false)
                }
                rewardPills(topH)
                    .opacity(pillsOn ? 1 : 0)
                    .animation(.easeOut(duration: 0.2), value: pillsOn)
            }
            .frame(width: width, height: topH + 10, alignment: .top)
            HStack(spacing: 3) {
                ForEach(Array(order.needs.enumerated()), id: \.offset) { _, it in
                    ZStack(alignment: .bottomTrailing) {
                        Sprite(Art.itemName(it)).frame(width: itemIcon, height: itemIcon)
                        if !missing.contains(it) {
                            Sprite("order_check").frame(width: itemIcon * 0.48, height: itemIcon * 0.48)
                        }
                    }
                }
            }
            .frame(width: width - 6, height: ticketH)
            .zIndex(1)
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
        .padding(.vertical, 4)
        .frame(width: width, height: height)
        .contentShape(Rectangle())
        .onTapGesture { store.focusOrder(order) }
        .accessibilityAddTraits(.isButton)
    }

    /// The genre's reward pills (Merge Restyle): small, one width, see-through dark, white numbers.
    private func rewardPills(_ h: CGFloat) -> some View {
        let all = Self.entries(order)
        let cap = min(4, max(1, Int((h + 2) / 19)))
        let shown = all.count > cap ? Array(all.prefix(cap - 1)) : all
        let hidden = all.count - shown.count
        let pillW: CGFloat = 48
        return VStack(alignment: .trailing, spacing: 2) {
            ForEach(shown, id: \.self) { e in
                HStack(spacing: 2) {
                    // r8: a reward without a number shows a bigger centred icon, never an empty pill
                    Sprite(e.icon).frame(width: e.text == nil ? 16 : 13, height: e.text == nil ? 16 : 13)
                        .colorMultiply(e.tint == nil ? .white : Self.tintColor(e.tint))
                    if let t = e.text {
                        Text(t).font(Theme.num(12)).foregroundColor(.white)
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 4)
                .frame(width: pillW, height: 17)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.38)))
                .overlay { if e.special { Shine(beat: store.idleBeat) } }
            }
            if hidden > 0 {
                Text("•••").font(Theme.font(12)).foregroundColor(.white)
                    .frame(width: pillW, height: 17)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.38)))
            }
        }
        .padding(.top, 2)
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
        case .treasurePack: return "pack_3"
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

/// A gold rim with a light band running across, for event rewards on order cards.
struct Shine: View {
    let beat: Int
    @State private var x: CGFloat = -1
    var body: some View {
        GeometryReader { g in
            RoundedRectangle(cornerRadius: 6)
                .stroke(Theme.gold, lineWidth: 1.5)
                .overlay(
                    LinearGradient(colors: [.clear, .white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: g.size.width * 0.45)
                        .offset(x: x * g.size.width)
                        .blendMode(.plusLighter)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .allowsHitTesting(false)
        .onChange(of: beat) { _ in
            x = -0.6
            withAnimation(.easeInOut(duration: 0.9)) { x = 1.2 }
        }
    }
}
