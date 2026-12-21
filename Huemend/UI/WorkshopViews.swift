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

/// «Мастерские долины»: the top-down valley map with 8 fenced plots, one workshop per villager.
/// Tap a plot: its panel shows what it makes, the batch timer, collect and upgrade. Under it the
/// hedgehog courier and his three crates.
struct WorkshopsPopup: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    let width: CGFloat
    @State private var pick = "willow"

    /// Plot centres on workshops_map (fractions), bottom plot first: the valley grows upwards.
    static let plots: [CGPoint] = [
        CGPoint(x: 0.74, y: 0.87), CGPoint(x: 0.29, y: 0.78), CGPoint(x: 0.72, y: 0.655), CGPoint(x: 0.21, y: 0.53),
        CGPoint(x: 0.81, y: 0.41), CGPoint(x: 0.23, y: 0.35), CGPoint(x: 0.74, y: 0.21), CGPoint(x: 0.26, y: 0.16),
    ]

    var body: some View {
        let mapW = width - 32
        let mapH = min(PopupHost.compact ? 250 : 330, mapW * 1.25)
        PopupCard(title: L10n.t("ws.title"), width: width, close: { store.overlay = nil }) {
            map(mapW, mapH).id(clock.second)
            detail(pick).id(clock.second)
            courier
            crates.id(clock.second)
        }
    }

    // MARK: map

    private func map(_ w: CGFloat, _ h: CGFloat) -> some View {
        // the map is portrait (9:16); show the band around the plots, scaled to the width
        let full = w * 16 / 9
        return ZStack(alignment: .topLeading) {
            if let img = Art.ui("workshops_map") {
                Image(uiImage: img).resizable().frame(width: w, height: full)
            }
            ForEach(Array(Workshops.order.enumerated()), id: \.offset) { i, v in
                plot(v, at: CGPoint(x: Self.plots[i].x * w, y: Self.plots[i].y * full), size: w * 0.3)
            }
            if store.game.courierActive {
                Sprite("courier").frame(width: w * 0.16, height: w * 0.16)
                    .position(x: w * 0.5, y: full * 0.6)
            }
        }
        .frame(width: w, height: full)
        .offset(y: -(full - h) * 0.55)
        .frame(width: w, height: h, alignment: .top)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 14))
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
                }
            }
            .frame(width: size, height: size)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white, lineWidth: pick == v ? 3 : 0))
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
            Sprite(lvl > 0 ? "workshop_\(v)_\(lvl - 1)" : "workshop_\(v)_0").frame(width: 58, height: 58)
                .saturation(lvl > 0 ? 1 : 0.2)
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
        .background(Stretch("panel_paper", corner: 0.25))
    }

    // MARK: courier + crates

    private var courier: some View {
        let g = store.game, s = store.state
        return HStack(spacing: 6) {
            Sprite("courier").frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.t("ws.courier")).font(Theme.font(13)).foregroundColor(Theme.ink)
                Text(g.courierActive
                     ? L10n.t("ws.courier.on", Self.clock((s.courierUntil ?? Date()).timeIntervalSinceNow))
                     : L10n.t("ws.courier.desc", Int(Workshops.courierHours)))
                    .font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.75)).lineLimit(2).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            CoinCostButton(price: Workshops.courierCoins, have: s.coins) { store.hireCourier() }
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Stretch("panel_paper", corner: 0.25))
    }

    @ViewBuilder private var crates: some View {
        let g = store.game, s = store.state
        if s.deliveries.isEmpty {
            Text(L10n.t("ws.crates.none")).font(Theme.font(12)).foregroundColor(Theme.ink).multilineTextAlignment(.center)
        } else {
            HStack(spacing: 6) {
                ForEach(Array(s.deliveries.enumerated()), id: \.offset) { i, d in
                    crate(i, d, can: g.canShip(i)).frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func crate(_ i: Int, _ d: Delivery, can: Bool) -> some View {
        let s = store.state
        return VStack(spacing: 3) {
            if let r = d.readyAt {
                Sprite("chest_energy_0").frame(width: 34, height: 34).opacity(0.4)
                Text(Self.clock(r.timeIntervalSinceNow)).font(Theme.num(12)).foregroundColor(Theme.ink)
            } else {
                HStack(spacing: 2) {
                    ForEach(d.needs.keys.sorted(), id: \.self) { v in
                        VStack(spacing: 0) {
                            Sprite("good_\(v)").frame(width: 26, height: 26)
                            Text("\(min(s.goods[v, default: 0], d.needs[v] ?? 0))/\(d.needs[v] ?? 0)")
                                .font(Theme.num(11))
                                .foregroundColor(s.goods[v, default: 0] >= (d.needs[v] ?? 0) ? Color(red: 0.1, green: 0.55, blue: 0.2) : Theme.ink)
                        }
                    }
                }
                HStack(spacing: 1) {
                    ForEach(Array(d.rewards.enumerated()), id: \.offset) { _, r in
                        HStack(spacing: 0) {
                            Sprite(OrderCard.icon(r)).frame(width: 18, height: 18)
                            if let n = OrderCard.amount(r) { Text("\(n)").font(Theme.num(10)).foregroundColor(Theme.ink) }
                        }
                    }
                }
                if can {
                    ArtButton(title: L10n.t("ws.ship"), skin: "btn_green", size: 12, enabled: true) { store.ship(i) }
                } else {
                    Button { store.skipDelivery(i) } label: {
                        HStack(spacing: 2) {
                            Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 9, weight: .black)).foregroundColor(Theme.ink)
                            Sprite("ic_coin").frame(width: 12, height: 12)
                            Text("\(Workshops.skipDeliveryCoins)").font(Theme.num(10)).foregroundColor(Theme.ink)
                        }
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(L10n.t("ws.skip"))
                }
            }
        }
        .padding(5)
        .frame(minHeight: 96)
        .background(Stretch("panel_paper", corner: 0.25))
        .environment(\.layoutDirection, .leftToRight)
    }

    static func hours(_ t: TimeInterval) -> String {
        let m = Int(t / 60)
        return m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h\(m % 60)"
    }
    static func clock(_ t: TimeInterval) -> String {
        let s = max(0, Int(t))
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
    }
}

/// «Монетный фонтан»: throw coins, the fountain fills (dry → water → golden) and pays chests.
struct FountainPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat

    var body: some View {
        let g = store.game, s = store.state
        let top = Fountain.steps.last ?? 1
        PopupCard(title: L10n.t("fountain.title"), width: width, close: { store.overlay = nil }) {
            Sprite("fountain_\(g.fountainStage)").frame(width: 150, height: 150)
                .shadow(color: Color.yellow.opacity(g.fountainStage == 2 ? 0.7 : 0), radius: 14)
            Text(L10n.t("fountain.desc")).font(Theme.font(13)).foregroundColor(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7)
            ZStack(alignment: .leading) {
                Stretch("bar_empty", corner: 0.45)
                Stretch("bar_gold", corner: 0.45)
                    .frame(width: max(14, (width - 64) * CGFloat(min(1, Double(s.fountainCoins) / Double(top)))))
                Outlined(text: "\(L10n.num(s.fountainCoins))/\(L10n.num(top))", size: 12).frame(maxWidth: .infinity)
            }
            .frame(width: width - 64, height: 18)
            .environment(\.layoutDirection, .leftToRight)
            if let k = g.fountainNext {
                HStack(spacing: 4) {
                    Text(L10n.t("fountain.next", L10n.num(Fountain.steps[k]))).font(Theme.font(12)).foregroundColor(Theme.ink)
                    ForEach(Array(Fountain.rewards(step: k).enumerated()), id: \.offset) { _, r in
                        HStack(spacing: 0) {
                            Sprite(OrderCard.icon(r)).frame(width: 24, height: 24)
                            if let n = OrderCard.amount(r) { Outlined(text: "\(n)", size: 11) }
                        }
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                HStack(spacing: 8) {
                    ForEach(Fountain.throwSizes, id: \.self) { n in
                        CoinCostButton(price: n, have: s.coins, size: 14) { store.throwCoins(n) }
                    }
                }
            } else {
                Outlined(text: L10n.t("fountain.done"), size: 15)
            }
        }
    }
}

/// «Гардероб жителей»: two outfits per villager for coins, wear one or none; all of them: +5 % coins.
struct WardrobePopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat

    var body: some View {
        let g = store.game
        PopupCard(title: L10n.t("wardrobe.title"), width: width, close: { store.overlay = nil }) {
            Text(L10n.t("wardrobe.desc", Wardrobe.fullSetBonus)).font(Theme.font(12)).foregroundColor(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
            if g.wardrobeComplete {
                Outlined(text: L10n.t("wardrobe.bonus", Wardrobe.fullSetBonus), size: 14)
            }
            let list = VStack(spacing: 6) {
                ForEach(Workshops.order.filter { g.workshopAvailable($0) && Art.has("outfit_\($0)_0") }, id: \.self) { v in
                    row(v)
                }
            }
            if RootView.forcedInsets != nil { list } else {
                ScrollView(.vertical, showsIndicators: false) { list }.frame(maxHeight: PopupHost.compact ? 360 : 460)
            }
        }
    }

    private func row(_ v: String) -> some View {
        let g = store.game, s = store.state
        let wearing = s.wearing[v]
        return HStack(spacing: 6) {
            Button { store.wear(v, nil) } label: {
                Portrait(villager: v, mood: "master").frame(width: 56, height: 56)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white, lineWidth: wearing == nil ? 3 : 0))
            }
            .buttonStyle(Squish())
            ForEach(Wardrobe.prices.indices, id: \.self) { k in
                VStack(spacing: 2) {
                    Button { if g.ownsOutfit(v, k) { store.wear(v, k) } } label: {
                        Sprite("outfit_\(v)_\(k)").frame(width: 70, height: 70)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white, lineWidth: wearing == k ? 3 : 0))
                    }
                    .buttonStyle(Squish())
                    if !g.ownsOutfit(v, k) {
                        CoinCostButton(price: Wardrobe.prices[k], have: s.coins, size: 11) { store.buyOutfit(v, k) }
                    } else if wearing == k {
                        Sprite("badge_check").frame(width: 18, height: 18)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(6)
        .background(Stretch("panel_paper", corner: 0.25))
    }
}
