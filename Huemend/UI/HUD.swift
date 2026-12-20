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

/// Orders: villager portrait, the items they want (ticked when on the board), "Give" when ready.
struct OrderStrip: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let orders = store.state.orders
        // fixed card width (Igor: a strip that scrolls left/right, every reward visible on each order):
        // three cards and a peek of the fourth say "there is more"
        let w = max(108, min(170, (width - 24 - 12) / 3.25))
        Group {
            // ImageRenderer (CI screenshots) draws ScrollView content blank: plain row there, same layout
            if RootView.forcedInsets != nil {
                row(orders, w)
            } else {
                ScrollView(.horizontal, showsIndicators: false) { row(orders, w) }
            }
        }
        .frame(width: width, height: height + 20)
        .padding(.top, -12)
        .padding(.bottom, -8)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func row(_ orders: [Order], _ w: CGFloat) -> some View {
        HStack(spacing: 6) {
            ForEach(orders) { o in
                OrderCard(store: store, order: o, width: w, height: height)
                    .zIndex(store.orderLine?.order == o.id ? 1 : 0)
                    // a delivered card hops up and away, the new one drops in with a bounce
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .scale(scale: 0.6)).combined(with: .opacity),
                        removal: .offset(y: -40).combined(with: .scale(scale: 1.15)).combined(with: .opacity)))
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)     // room for the reward chip on the bubble's top edge
        .padding(.bottom, 8)   // and for the Give button hanging on the bubble's bottom edge
        .frame(minWidth: width, alignment: orders.count * Int(w + 6) < Int(width) ? .center : .leading)
        .animation(.spring(response: 0.45, dampingFraction: 0.6), value: orders.map(\.id))
    }
}

struct OrderCard: View {
    @ObservedObject var store: GameStore
    let order: Order
    let width: CGFloat
    let height: CGFloat
    @State private var pulse = false

    var body: some View {
        let ready = store.game.canDeliver(order)
        let missing = store.game.missing(for: order)
        let almost = !ready && missing.count == 1 && order.needs.count > 1
        let n = CGFloat(max(1, order.needs.count))
        // Genre layout (Igor's references): the villager stands above the board, the order is a bubble below
        let bubbleH = height * 0.52
        let bustH = height - bubbleH * 0.78
        // head and shoulders with air above the ears, never wider than the card (Igor: "characters don't fit")
        let figH = min(bustH / 0.66, width / 0.86)
        let itemIcon = min((width - 14) / n, bubbleH * 0.5)
        ZStack(alignment: .bottom) {
            Sprite("vil_\(order.villager)_\(ready ? "joy" : "master")")
                .frame(width: figH * 0.85, height: figH)
                .padding(.top, bustH * 0.1)
                .frame(width: width, height: bustH, alignment: .top)
                .clipped()
                .frame(maxHeight: .infinity, alignment: .top)
                .scaleEffect(pulse ? 1.04 : 1, anchor: .bottom)
            VStack(spacing: 1) {
                HStack(spacing: 0) {
                    ForEach(Array(order.needs.enumerated()), id: \.offset) { _, it in
                        ZStack(alignment: .bottomTrailing) {
                            Sprite(Art.itemName(it)).frame(width: itemIcon, height: itemIcon)
                            if !missing.contains(it) { Sprite("order_check").frame(width: itemIcon * 0.42, height: itemIcon * 0.42) }
                        }
                    }
                }
                // everything else this order pays, always visible on the card
                rewardRow
            }
            .frame(width: width, height: bubbleH)
            .overlay(alignment: .bottom) {
                if ready {
                    Button { store.deliver(order) } label: {
                        Outlined(text: L10n.t("btn.give"), size: 14)
                            .padding(.horizontal, 12).padding(.vertical, 4)
                            .background(Stretch("btn_green"))
                    }
                    .buttonStyle(Squish())
                    .scaleEffect(pulse ? 1.08 : 0.96)
                    .offset(y: 6)
                    .onAppear { withAnimation(.easeInOut(duration: 0.7).repeatCount(6, autoreverses: true)) { pulse = true } }
                }
            }
            .background(
                Stretch("order_bubble", corner: 0.3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(ready ? Color(red: 0.4, green: 0.8, blue: 0.3) : (almost ? Color.orange : .clear), lineWidth: 3)
                    )
            )
            // reward chip on the bubble's top edge, like the genre's "+280"
            .overlay(alignment: .top) {
                rewardChip(coins: true, extras: false)
                .offset(y: -11)
            }
        }
        .frame(width: width, height: height)
        .contentShape(Rectangle())
        .onTapGesture { store.focusOrder(order) }
        .accessibilityAddTraits(.isButton)
    }

    /// Extra rewards under the items: energy, gems, chests, gifts, album packs, brushes, the ×2 colour.
    @ViewBuilder private var rewardRow: some View {
        let all = order.rewards
        // r5: never overflow a narrow card (SE, 4 villagers): show what fits, then "+N"
        let room = max(1, Int((width - 10) / 40) - (order.bonusColor != nil ? 1 : 0))
        let list = Array(all.prefix(min(3, room)))
        let hidden = all.count - list.count
        if !all.isEmpty || order.bonusColor != nil {
            HStack(spacing: 3) {
                ForEach(Array(list.enumerated()), id: \.offset) { _, r in
                    HStack(spacing: 0) {
                        Sprite(Self.icon(r)).frame(width: 17, height: 17)
                        if let n = Self.amount(r) {
                            Text("+\(n)").font(Theme.font(12)).foregroundColor(Theme.ink).fixedSize()
                        }
                    }
                }
                if hidden > 0 {
                    Text("+\(hidden)").font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.7)).fixedSize()
                }
                if let c = order.bonusColor {
                    // the colour is a bonus, not a condition: "any colour fits, this one pays ×2"
                    HStack(spacing: 0) {
                        Sprite("ic_potion").frame(width: 15, height: 15).colorMultiply(colorOf(c))
                        Text("×2").font(Theme.font(12)).foregroundColor(Theme.ink).fixedSize()
                    }
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.9)
            .frame(maxWidth: width - 10)
        }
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

    private func rewardChip(coins: Bool, extras: Bool) -> some View {
        HStack(spacing: 2) {
            Sprite("ic_star").frame(width: 15, height: 15)
            Text("+\(order.stars)").font(Theme.font(14)).foregroundColor(.white).fixedSize()
                .shadow(color: Theme.ink.opacity(0.9), radius: 0, x: 1, y: 1)
            if coins && order.coins > 0 {
                Sprite("ic_coin").frame(width: 15, height: 15).padding(.leading, 3)
                Text("+\(order.coins)").font(Theme.font(14)).foregroundColor(.white).fixedSize()
                    .shadow(color: Theme.ink.opacity(0.9), radius: 0, x: 1, y: 1)
            }
            if extras {
                if order.bigOfDay { Sprite("ic_gift").frame(width: 16, height: 16) }
                if let c = order.bonusColor {
                    // the colour is a bonus, not a condition: "any colour fits, this one pays ×2"
                    Sprite("ic_potion").frame(width: 14, height: 14).colorMultiply(colorOf(c))
                    Text("×2").font(Theme.font(12)).foregroundColor(Theme.gold).fixedSize()
                        .shadow(color: Theme.ink.opacity(0.9), radius: 0, x: 1, y: 1)
                }
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 2)
        .background(Stretch("reward_chip", corner: 0.45))
        .fixedSize()
    }

    private func colorOf(_ c: PaintColor) -> Color {
        switch c {
        case .red: return .red
        case .yellow: return .yellow
        case .blue: return .blue
        case .orange: return .orange
        case .green: return .green
        case .purple: return .purple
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
        let luckyLeft = max(0, Int((store.state.luckyBoostUntil ?? .distantPast).timeIntervalSinceNow))
        let lucky = luckyLeft > 0
        let daily = store.tutorial.isDone
        let race = daily && store.state.race != nil
        let mini = daily && Game.miniGamesLive && store.state.level >= MiniGames.minLevel
        let album = daily && (store.state.level >= MiniGames.albumLevel || store.state.packs.values.contains { $0 > 0 }) && !(tease && lucky)
        let marathon = daily && store.game.isMarathon && store.game.marathonNext != nil
        let boost = store.game.boostOptions.count > 1
        let barW = max(40, width - 32 - (tease ? 92 : 0) - (lucky ? 84 : 0) - (daily ? 44 : 0) - (race ? 44 : 0) - (mini ? 44 : 0) - (album ? 44 : 0) - (marathon ? 44 : 0) - (boost ? 60 : 0))
        HStack(spacing: 8) {
            if boost { BoostButton(store: store) }
            if daily { DailyButton(store: store) }
            if marathon { MarathonButton(store: store) }
            if race { RaceButton(store: store) }
            if mini { MiniButton(store: store) }
            if album { AlbumButton(store: store) }
            if lucky {
                // lucky hour bought in the starter pack: visible, with time left
                HStack(spacing: 3) {
                    Sprite("ic_hourglass").frame(width: 18, height: 18)
                    Outlined(text: luckyLeft >= 3600 ? "\(luckyLeft / 3600)h" : "\(luckyLeft / 60 + 1)m", size: 13)
                }
                .frame(width: 76, height: 28)
                .background(Stretch("btn_green", corner: 0.4))
                .overlay(alignment: .top) {
                    Outlined(text: L10n.t("fx.lucky"), size: 12).offset(y: -10)
                }
            }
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
            .frame(width: barW, height: 22)
            if tease {
                Button { store.buyFrenzy() } label: {
                    HStack(spacing: 3) {
                        Sprite("ic_gem").frame(width: 16, height: 16)
                        Outlined(text: "\(Shop.frenzyGems)", size: 14)
                    }
                    .frame(width: 84, height: 30)
                    .background(Stretch("btn_purple"))
                }
                .buttonStyle(Squish())
                .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: width, height: 30)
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
