import SwiftUI
import HueCore

/// Green coin button used by every coin sink screen: arrow/label + coin + price, grey when short.
struct CoinCostButton: View {
    let price: Int
    let have: Int
    var label: String?
    var size: CGFloat = 13
    let action: () -> Void

    var body: some View {
        Button { action() } label: {
            HStack(spacing: 3) {
                if let label { Outlined(text: label, size: size) }
                Sprite("ic_coin").frame(width: size + 3, height: size + 3)
                Outlined(text: L10n.num(price, shortFrom: 10_000), size: size)
            }
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(Stretch(have >= price ? "btn_green" : "btn_grey"))
        }
        .buttonStyle(Squish())
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// «Мастерские долины» as its own full screen: the valley map fills the screen, one fenced plot
/// per villager. Tap a plot: the wooden sheet at the bottom shows what it makes, the batch timer,
/// collect and upgrade. The hedgehog courier walks the path while hired; his three crates sit in
/// equal cards under the workshop card.
struct WorkshopsScreen: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    let size: CGSize
    let safeTop: CGFloat
    let safeBottom: CGFloat
    @State private var pick = "willow"
    @State private var walk = false

    /// Plot centres on workshops_map (fractions), bottom plot first: the valley grows upwards.
    static let plots: [CGPoint] = [
        CGPoint(x: 0.74, y: 0.87), CGPoint(x: 0.29, y: 0.78), CGPoint(x: 0.72, y: 0.655), CGPoint(x: 0.21, y: 0.53),
        CGPoint(x: 0.81, y: 0.41), CGPoint(x: 0.23, y: 0.35), CGPoint(x: 0.74, y: 0.21), CGPoint(x: 0.26, y: 0.16),
    ]

    var body: some View {
        let W = size.width, H = size.height
        let sheetW = min(W - 16, 520)
        let sheetH: CGFloat = 96 + 8 + 150 + 20
        ZStack(alignment: .top) {
            map(W, H - sheetH - max(safeBottom, 8) + 30).id(clock.second)
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Button { Sound.play(.click); store.overlay = nil } label: { Sprite("btn_close").frame(width: 42, height: 42) }
                        .buttonStyle(Squish()).accessibilityLabel(L10n.t("btn.close"))
                    Outlined(text: L10n.t("ws.title"), size: 20)
                        .padding(.horizontal, 16).padding(.vertical, 5)
                        .background(Stretch("btn_purple", corner: 0.3))
                    Spacer(minLength: 0)
                    courierChip.id(clock.second)
                }
                .padding(.horizontal, 10)
                .padding(.top, safeTop + 4)
                Spacer(minLength: 0)
                VStack(spacing: 8) {
                    detail(pick).id(clock.second).frame(height: 96)
                    crates.id(clock.second).frame(height: 150)
                }
                .padding(10)
                .frame(width: sheetW)
                .background(Stretch("panel", corner: 0.22))
                .padding(.bottom, max(safeBottom, 8))
            }
        }
        .frame(width: W, height: H)
        .background(Color(red: 0.45, green: 0.62, blue: 0.35).ignoresSafeArea())
        .onAppear {
            guard RootView.forcedInsets == nil else { return }
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { walk = true }
        }
    }

    // MARK: map

    /// The portrait map fills the width; its plot band is fitted into the free height above the sheet.
    private func map(_ w: CGFloat, _ h: CGFloat) -> some View {
        let full = max(h / 0.82, w * 16 / 9)
        let mw = full * 9 / 16
        return ZStack(alignment: .topLeading) {
            if let img = Art.ui("workshops_map") {
                Image(uiImage: img).resizable().frame(width: mw, height: full)
            }
            ForEach(Array(Workshops.order.enumerated()), id: \.offset) { i, v in
                plot(v, at: CGPoint(x: Self.plots[i].x * mw, y: Self.plots[i].y * full), size: min(mw * 0.3, 150))
            }
            if store.game.courierActive {
                Sprite("courier").frame(width: mw * 0.15, height: mw * 0.15)
                    .scaleEffect(x: walk ? -1 : 1, y: 1)
                    .position(x: mw * (walk ? 0.58 : 0.42), y: full * (walk ? 0.45 : 0.7))
            }
        }
        .frame(width: mw, height: full)
        .offset(x: (w - mw) / 2, y: -(full - h) * 0.85)
        .frame(width: w, height: h, alignment: .topLeading)
        .clipped()
        .ignoresSafeArea()
    }

    private var courierChip: some View {
        let g = store.game, s = store.state
        return HStack(spacing: 4) {
            Sprite("courier").frame(width: 38, height: 38)
            if g.courierActive {
                Outlined(text: Self.clock((s.courierUntil ?? Date()).timeIntervalSinceNow), size: 13)
            } else {
                CoinCostButton(price: Workshops.courierCoins, have: s.coins, size: 13) { store.hireCourier() }
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 2)
        .background(Capsule().fill(Theme.ink.opacity(0.5)))
        .accessibilityLabel(L10n.t("ws.courier"))
    }

    private func plot(_ v: String, at p: CGPoint, size: CGFloat) -> some View {
        let g = store.game
        let lvl = g.workshopLevel(v)
        let open = g.workshopAvailable(v)
        let ready = g.workshopReady(v)
        return Button {
            Sound.play(.click)
            if ready > 0 { store.collectWorkshop(v) }
            pick = v
        } label: {
            ZStack(alignment: .top) {
                if ready > 0 {
                    HaloGlow(size: size * 1.05).offset(y: 0)
                }
                if lvl > 0 {
                    Sprite("workshop_\(v)_\(lvl - 1)").frame(width: size, height: size)
                } else {
                    Portrait(villager: v, mood: "master").frame(width: size * 0.5, height: size * 0.5)
                        .saturation(open ? 1 : 0).opacity(open ? 1 : 0.6)
                        .offset(y: size * 0.2)
                }
                if ready > 0 {
                    HStack(spacing: 1) {
                        Sprite("good_\(v)").frame(width: 22, height: 22)
                        Outlined(text: "\(ready)", size: 12)
                    }
                    .padding(.horizontal, 5).padding(.vertical, 1)
                    .background(Capsule().fill(Color.black.opacity(0.45)))
                    .offset(y: -6)
                    Twinkles(size: size, count: 4)
                }
            }
            .frame(width: size, height: size)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.gold, lineWidth: pick == v ? 3 : 0)
                .shadow(color: Theme.gold, radius: pick == v ? 5 : 0))
        }
        .buttonStyle(Squish())
        .position(p)
        .accessibilityLabel(L10n.t("ws.name.\(v)"))
    }

    // MARK: detail

    @ViewBuilder private func detail(_ v: String) -> some View {
        let g = store.game, s = store.state
        let lvl = g.workshopLevel(v)
        HStack(spacing: 8) {
            ZStack {
                Sprite(lvl > 0 ? "tile_glow" : "tile_slot").frame(width: 70, height: 70)
                Sprite(lvl > 0 ? "workshop_\(v)_\(lvl - 1)" : "workshop_\(v)_0").frame(width: 64, height: 64)
                    .saturation(lvl > 0 ? 1 : 0.2)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(L10n.t("ws.name.\(v)")).font(Theme.font(14)).foregroundColor(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
                    ForEach(0..<Workshops.maxLevel, id: \.self) { i in
                        Image(systemName: i < lvl ? "star.fill" : "star").font(.system(size: 9, weight: .black))
                            .foregroundColor(i < lvl ? Color(red: 1, green: 0.78, blue: 0.2) : Theme.ink.opacity(0.35))
                    }
                }
                HStack(spacing: 3) {
                    Sprite("good_\(v)").frame(width: 20, height: 20)
                    Text("\(s.goods[v, default: 0])").font(Theme.num(14)).foregroundColor(Theme.ink)
                    if lvl > 0 {
                        Text("· " + L10n.t("ws.rate", Workshops.yield(level: lvl), Self.hours(Workshops.cycle(v))))
                            .font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.75)).lineLimit(1).minimumScaleFactor(0.6)
                    }
                }
                if lvl > 0, let left = g.workshopNext(v) {
                    Text(L10n.t("ws.next", Self.clock(left))).font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.75))
                } else if lvl > 0 {
                    Text(L10n.t("ws.full")).font(Theme.font(11)).foregroundColor(Color(red: 0.75, green: 0.3, blue: 0.1))
                } else if !g.workshopAvailable(v) {
                    Text(L10n.t("ws.locked")).font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.75)).lineLimit(2).minimumScaleFactor(0.7)
                }
            }
            Spacer(minLength: 0)
            if g.workshopAvailable(v), let p = g.workshopPrice(v) {
                CoinCostButton(price: p, have: s.coins, label: lvl == 0 ? L10n.t("ws.build") : "↑") { store.upgradeWorkshop(v) }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Stretch("panel_paper", corner: 0.25))
    }

    // MARK: crates

    @ViewBuilder private var crates: some View {
        let g = store.game, s = store.state
        if s.deliveries.isEmpty {
            Text(L10n.t("ws.crates.none")).font(Theme.font(12)).foregroundColor(Theme.ink).multilineTextAlignment(.center)
        } else {
            HStack(spacing: 6) {
                ForEach(Array(s.deliveries.enumerated()), id: \.offset) { i, d in
                    crate(i, d, can: g.canShip(i)).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }

    private func crate(_ i: Int, _ d: Delivery, can: Bool) -> some View {
        let s = store.state
        return VStack(spacing: 3) {
            ZStack {
                if can { HaloGlow(size: 62) }
                Sprite(can ? "race_chest_0_open" : "race_chest_0").frame(width: 46, height: 44)
                    .saturation(d.readyAt == nil ? 1 : 0).opacity(d.readyAt == nil ? 1 : 0.5)
                if can { Twinkles(size: 56, count: 4) }
            }
            .frame(height: 46)
            if let r = d.readyAt {
                Outlined(text: Self.clock(r.timeIntervalSinceNow), size: 14)
            } else {
                HStack(spacing: 3) {
                    ForEach(d.needs.keys.sorted(), id: \.self) { v in
                        let have = s.goods[v, default: 0], need = d.needs[v] ?? 0
                        ZStack {
                            Sprite("tile_slot").frame(width: 34, height: 34)
                            Sprite("good_\(v)").frame(width: 26, height: 26)
                            Outlined(text: "\(min(have, need))/\(need)", size: 10,
                                     color: have >= need ? Color(red: 0.6, green: 1, blue: 0.5) : .white)
                                .offset(y: 15)
                        }
                    }
                }
                HStack(spacing: 2) {
                    ForEach(Array(d.rewards.enumerated()), id: \.offset) { _, r in
                        HStack(spacing: 0) {
                            Sprite(OrderCard.icon(r)).frame(width: 18, height: 18)
                            if let n = OrderCard.amount(r) { Outlined(text: "\(n)", size: 11) }
                        }
                    }
                }
                .padding(.horizontal, 5).padding(.vertical, 1)
                .background(Capsule().fill(Theme.ink.opacity(0.45)))
                if can {
                    ArtButton(title: L10n.t("ws.ship"), skin: "btn_green", size: 12, enabled: true) { store.ship(i) }
                } else {
                    Button { store.skipDelivery(i) } label: {
                        HStack(spacing: 2) {
                            Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 9, weight: .black)).foregroundColor(.white)
                            Sprite("ic_coin").frame(width: 12, height: 12)
                            Outlined(text: "\(Workshops.skipDeliveryCoins)", size: 11)
                        }
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Stretch(s.coins >= Workshops.skipDeliveryCoins ? "btn_purple" : "btn_grey", corner: 0.4))
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(L10n.t("ws.skip"))
                }
            }
        }
        .padding(.horizontal, 4).padding(.vertical, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Stretch("panel_dark", corner: 0.2))
        .environment(\.layoutDirection, .leftToRight)
    }

    static func hours(_ t: TimeInterval) -> String {
        let f = DateComponentsFormatter()
        f.allowedUnits = [.hour, .minute]
        f.unitsStyle = .abbreviated
        var cal = Calendar.current
        cal.locale = Locale(identifier: L10n.lang)
        f.calendar = cal
        return f.string(from: t) ?? "\(Int(t / 3600))"
    }
    static func clock(_ t: TimeInterval) -> String {
        let s = max(0, Int(t))
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
    }
}

/// «Монетный фонтан»: throw coins, the fountain fills (dry → water → golden) and pays chests.
/// The fountain stands on the village square in a warm halo; thrown coins fly in and splash.
/// Under it the 8 gifts of the month sit on wooden slots: done ones ticked, the next one glowing.
struct FountainPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @State private var thrown = 0

    var body: some View {
        let g = store.game, s = store.state
        let top = Fountain.steps.last ?? 1
        let w = width - 32
        let h: CGFloat = PopupHost.compact ? 190 : 230
        let hero = h * 0.78
        PopupCard(title: L10n.t("fountain.title"), width: width, close: { store.overlay = nil }) {
            SceneStage(scene: "loc_square", width: w, height: h, focusY: 0.55) {
                ZStack {
                    HaloGlow(color: g.fountainStage == 2 ? Theme.gold : Color(red: 0.7, green: 0.9, blue: 1), size: hero * 1.25)
                    Sprite("fountain_\(g.fountainStage)").frame(width: hero, height: hero)
                        .shadow(color: Theme.ink.opacity(0.4), radius: 6, y: 5)
                    Twinkles(size: hero * 1.1)
                    BurstPop(trigger: thrown, sprite: "paint_burst_2", size: hero * 0.7).offset(y: -hero * 0.1)
                }
                .offset(y: -h * 0.06)
                CoinFlight(trigger: thrown, from: CGPoint(x: w / 2, y: h + 20), to: CGPoint(x: w / 2, y: h * 0.4))
                VStack {
                    Spacer()
                    ZStack(alignment: .leading) {
                        Stretch("bar_empty", corner: 0.45)
                        Stretch("bar_gold", corner: 0.45)
                            .frame(width: max(14, (w - 40) * CGFloat(min(1, Double(s.fountainCoins) / Double(top)))))
                        HStack(spacing: 3) {
                            Sprite("ic_coin").frame(width: 16, height: 16)
                            Outlined(text: "\(L10n.num(s.fountainCoins))/\(L10n.num(top))", size: 13)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(width: w - 40, height: 20)
                    .environment(\.layoutDirection, .leftToRight)
                    .padding(.bottom, 10)
                }
            }
            Text(L10n.t("fountain.desc")).font(Theme.font(12)).foregroundColor(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
            track(w)
            if g.fountainNext != nil {
                HStack(spacing: 8) {
                    ForEach(Fountain.throwSizes, id: \.self) { n in
                        CoinCostButton(price: n, have: s.coins, size: 15) {
                            let before = s.fountainCoins
                            store.throwCoins(n)
                            if store.state.fountainCoins != before { thrown += 1 }
                        }
                    }
                }
            } else {
                Outlined(text: L10n.t("fountain.done"), size: 15)
            }
        }
    }

    /// The month's 8 gifts, 4 per row: its first reward on a slot and the coins it needs under it.
    private func track(_ w: CGFloat) -> some View {
        let paid = store.state.fountainPaid
        let tile = min(56, (w - 3 * 8) / 4 * 0.78)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 6) {
            ForEach(Fountain.steps.indices, id: \.self) { k in
                VStack(spacing: 1) {
                    ZStack {
                        RewardTile(reward: Fountain.rewards(step: k).last ?? .energy(0), size: tile,
                                   look: k < paid ? .done : (k == paid ? .next : .plain), beat: thrown)
                        if Fountain.rewards(step: k).count > 1, let r = Fountain.rewards(step: k).first {
                            Sprite(OrderCard.icon(r)).frame(width: tile * 0.36, height: tile * 0.36)
                                .offset(x: -tile * 0.34, y: tile * 0.3)
                                .opacity(k < paid ? 0.5 : 1)
                        }
                    }
                    Text(L10n.num(Fountain.steps[k], shortFrom: 1000)).font(Theme.num(11))
                        .foregroundColor(k == paid ? Color(red: 0.75, green: 0.4, blue: 0.05) : Theme.ink.opacity(0.75))
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// «Гардероб жителей»: two outfits per villager for coins, wear one or none; all of them: +5 % coins.
/// A collection bar with the bonus seal on top; each villager is a shelf: their face in a gold ring,
/// outfits on wooden stands, the worn one glowing.
struct WardrobePopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    /// The outfit on the big stage: villager + outfit index (nil = their everyday look).
    @State private var pickV: String?
    @State private var pickK: Int?

    var body: some View {
        let g = store.game, s = store.state
        let list = Workshops.order.filter { g.workshopAvailable($0) && Art.has("outfit_\($0)_0") }
        let all = Workshops.order.filter { Art.has("outfit_\($0)_0") }.count * Wardrobe.prices.count
        let owned = s.outfits.count
        PopupCard(title: L10n.t("wardrobe.title"), width: width, close: { store.overlay = nil }) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("wardrobe.desc", Wardrobe.fullSetBonus)).font(Theme.font(12)).foregroundColor(Theme.ink)
                        .lineLimit(2).minimumScaleFactor(0.7)
                    ZStack(alignment: .leading) {
                        Stretch("bar_empty", corner: 0.45)
                        Stretch("bar_gold", corner: 0.45)
                            .frame(width: max(14, (width - 130) * CGFloat(min(1, Double(owned) / Double(max(1, all))))))
                        Outlined(text: "\(owned)/\(all)", size: 12).frame(maxWidth: .infinity)
                    }
                    .frame(width: width - 130, height: 18)
                }
                ZStack {
                    if g.wardrobeComplete { HaloGlow(size: 74) }
                    Sprite("tag_burst").frame(width: 56, height: 56)
                        .saturation(g.wardrobeComplete ? 1 : 0.35)
                    Outlined(text: "+\(Wardrobe.fullSetBonus)%", size: 15)
                }
                .frame(width: 60, height: 60)
            }
            .environment(\.layoutDirection, .leftToRight)
            if let v = pickV ?? list.first { stage(v, pickV == nil ? s.wearing[v] : pickK) }
            // CI renders can't scroll: show the first two shelves there so the card fits the screen
            let rows = VStack(spacing: 6) { ForEach(RootView.forcedInsets != nil ? Array(list.prefix(2)) : list, id: \.self) { v in row(v) } }
            if RootView.forcedInsets != nil { rows } else {
                ScrollView(.vertical, showsIndicators: false) { rows }.frame(maxHeight: PopupHost.compact ? 200 : 300)
            }
        }
    }

    /// The big preview: the villager in the picked outfit on the village square, breathing and
    /// swaying, in a halo with stars; buy or wear right under it.
    @ViewBuilder private func stage(_ v: String, _ k: Int?) -> some View {
        let g = store.game, s = store.state
        let w = width - 32
        let h: CGFloat = PopupHost.compact ? 200 : 250
        SceneStage(scene: "loc_square", width: w, height: h, focusY: 0.7) {
            ZStack {
                HaloGlow(size: h * 0.95)
                Twinkles(size: h * 0.9, count: 6)
                Group {
                    if let k { Sprite("outfit_\(v)_\(k)") } else { Sprite("vil_\(v)_master") }
                }
                .frame(width: h * 0.72, height: h * 0.82)
                .modifier(Idle(seed: v.count))
                .shadow(color: Theme.ink.opacity(0.35), radius: 6, y: 4)
                .id("\(v)\(k ?? -1)")
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
            .offset(y: -h * 0.04)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    if let k, !g.ownsOutfit(v, k) {
                        CoinCostButton(price: Wardrobe.prices[k], have: s.coins, size: 15) { store.buyOutfit(v, k) }
                    } else if s.wearing[v] == k {
                        Sprite("badge_check").frame(width: 30, height: 30)
                    } else {
                        ArtButton(title: "✓", skin: "btn_green", size: 15, enabled: true) { store.wear(v, k) }
                    }
                }
                .padding(10)
            }
        }
    }

    private func row(_ v: String) -> some View {
        let g = store.game, s = store.state
        let wearing = s.wearing[v]
        let stand: CGFloat = PopupHost.compact ? 76 : 88
        return HStack(spacing: 6) {
            Button { Sound.play(.click); pickV = v; pickK = nil; store.wear(v, nil) } label: {
                VStack(spacing: 2) {
                    ZStack {
                        Sprite("order_slot").frame(width: 60, height: 60)
                        Portrait(villager: v, mood: "master").frame(width: 50, height: 50).clipShape(Circle())
                    }
                }
            }
            .buttonStyle(Squish())
            ForEach(Wardrobe.prices.indices, id: \.self) { k in
                let own = g.ownsOutfit(v, k)
                VStack(spacing: 2) {
                    Button {
                        Sound.play(.click)
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { pickV = v; pickK = k }
                        if own { store.wear(v, k) }
                    } label: {
                        ZStack {
                            Sprite(wearing == k ? "tile_glow" : "tile_slot").frame(width: stand, height: stand)
                            if wearing == k { HaloGlow(size: stand * 0.9) }
                            // same height for every outfit, feet on one line: wide and narrow art no longer jump
                            Sprite("outfit_\(v)_\(k)").frame(width: stand * 0.86, height: stand * 0.9)
                                .frame(width: stand, height: stand, alignment: .bottom).padding(.bottom, stand * 0.1)
                                .saturation(own ? 1 : 0.75)
                            if pickV == v && pickK == k {
                                RoundedRectangle(cornerRadius: 12).stroke(Theme.gold, lineWidth: 3).frame(width: stand, height: stand)
                            }
                            if wearing == k {
                                Sprite("badge_check").frame(width: 22, height: 22).offset(x: stand * 0.36, y: -stand * 0.36)
                            }
                        }
                    }
                    .buttonStyle(Squish())
                    if !own {
                        CoinCostButton(price: Wardrobe.prices[k], have: s.coins, size: 12) { store.buyOutfit(v, k) }
                    } else {
                        Color.clear.frame(height: 24)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(6)
        .background(Stretch("panel_paper", corner: 0.25))
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// Gentle breathing + sway for a standing villager (off in screenshots and with Reduce Motion).
struct Idle: ViewModifier {
    var seed = 0
    @State private var on = false
    @Environment(\.accessibilityReduceMotion) private var still
    func body(content: Content) -> some View {
        content
            .scaleEffect(x: on ? 1.015 : 0.995, y: on ? 0.985 : 1.02, anchor: .bottom)
            .rotationEffect(.degrees(on ? 1.8 : -1.8), anchor: .bottom)
            .onAppear {
                guard !still, RootView.forcedInsets == nil else { return }
                withAnimation(.easeInOut(duration: 1.3 + Double(seed % 3) * 0.15).repeatForever(autoreverses: true)) { on = true }
            }
    }
}
