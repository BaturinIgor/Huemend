//
//  ShopViews.swift
//  Gem shop (first purchase ×2), piggy bank, and "so close" offers: rescue when energy runs out
//  next to a nearly done order, level/chapter push, starter pack with a 48 h timer.
//  All art from the shop sheets; no system UI.
//

import SwiftUI
import HueCore

/// What a product gives, as icon + amount chips.
struct ProductChips: View {
    let id: String
    var size: CGFloat = 40
    var firstDouble = false

    var body: some View {
        HStack(spacing: min(10, size * 0.3)) {
            ForEach(Array(chips.enumerated()), id: \.offset) { _, c in
                VStack(spacing: 0) {
                    Sprite(c.0).frame(width: size, height: size)
                    Outlined(text: c.1, size: max(size < 14 ? 9 : 12, size * 0.4))
                        .fixedSize()
                }
            }
        }
    }

    private var chips: [(String, String)] {
        guard let p = Shop.product(id) else { return [] }
        var r: [(String, String)] = []
        if p.gems > 0 { r.append(("ic_gems", "+\(L10n.num(p.isGemPack && firstDouble ? p.gems * 2 : p.gems))")) }
        if p.energy > 0 { r.append(("ic_energy", "+\(p.energy)")) }
        if p.stars > 0 { r.append(("ic_star", "+\(p.stars)")) }
        if let t = p.giftTier { r.append(("gift_\(min(3, t))", "+1")) }
        if p.frenzy { r.append(("hud_bar_rainbow", L10n.duration(Balance().frenzyDuration))) }
        if p.luckyBoost > 0 { r.append(("ic_hourglass", L10n.duration(p.luckyBoost))) }
        if let s = p.skin { r.append(("plum_skin_\(s)", "")) }
        if p.brushes > 0 { r.append(("brush_3", "+\(p.brushes)")) }
        for (k, n) in Dictionary(grouping: p.packs, by: { $0 }).sorted(by: { $0.key < $1.key }) {
            r.append(("pack_\(PackKind.allCases.firstIndex(of: k) ?? 0)", "×\(n.count)"))
        }
        if p.jokers > 0 { r.append(("card_joker", "×\(p.jokers)")) }
        return r
    }
}

/// What the less obvious icons of a bundle do, one short line each (r10: "1h", "20s" and "+1" explained nothing).
struct ProductNotes: View {
    let id: String
    var body: some View {
        let p = Shop.product(id)
        VStack(alignment: .leading, spacing: 3) {
            if let t = p?.giftTier { line("gift_\(min(3, t))", L10n.t("piece.gift")) }
            if p?.frenzy == true { line("hud_bar_rainbow", L10n.t("bonus.frenzy")) }
            if (p?.luckyBoost ?? 0) > 0 { line("ic_hourglass", L10n.t("bonus.lucky")) }
        }
    }

    private func line(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 6) {
            Sprite(icon).frame(width: 18, height: 18)
            Text(text).font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.8))
                .lineLimit(2).minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Price button: store price, grey while a purchase runs.
struct PriceButton: View {
    @ObservedObject var shop = Purchases.shared
    let id: String
    var size: CGFloat = 18
    var skin = "btn_green"

    var body: some View {
        ArtButton(title: shop.price(id), skin: skin, size: size, enabled: shop.busy == nil) {
            shop.buy(id)
        }
    }
}

struct ShopPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @State private var odds = false

    var body: some View {
        let s = store.state
        let col = (width - 32 - 16) / 3
        PopupCard(title: L10n.t("shop.title"), width: width, close: { store.overlay = nil }) {
            // r6: on SE the shop was taller than the screen (title cut). It scrolls only when it can't fit.
            if RootView.forcedInsets != nil {
                // ImageRenderer (CI shots) draws ScrollView content blank: the same window the player
                // sees before scrolling (r11: the flat list was taller than the screen and cut the title)
                rows(s, col)
                    .frame(maxHeight: PopupHost.screenH * 0.72 / PopupHost.scale, alignment: .top)
                    .clipped()
                    .mask(VStack(spacing: 0) {
                        Color.black
                        LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 26)
                    })
            } else {
                ViewThatFits(in: .vertical) {
                    rows(s, col)
                    ScrollView(.vertical, showsIndicators: false) { rows(s, col) }
                        .frame(maxHeight: UIScreen.main.bounds.height * 0.72 / PopupHost.scale)
                }
            }
        }
    }

    @ViewBuilder private func rows(_ s: GameState, _ col: CGFloat) -> some View {
        VStack(spacing: 10) {
            if !s.purchased.contains("starter"), starterOpen {
                starterRow
            }
            if store.game.buyChainNextBonus > 0 {
                HStack(spacing: 4) {
                    Sprite("ic_gem").frame(width: 18, height: 18)
                    Outlined(text: L10n.t("shop.chain", store.game.buyChainNextBonus), size: 14, color: Theme.gold)
                }
            }
            if store.game.isLadderOpen, s.ladderStep < Game.ladderSteps {
                ladderRow
            }
            onePlusRow
            if s.piggyGems > 0 {
                piggyRow
            }
            if !s.firstPurchaseDone {
                // r11: one banner says it once (six ×2 stamps read as a permanent sale)
                HStack(spacing: 6) {
                    ZStack {
                        Sprite("tag_burst")
                        Outlined(text: "×2", size: 14)
                    }
                    .frame(width: 36, height: 36)
                    .rotationEffect(.degrees(-10))
                    Outlined(text: L10n.t("shop.first"), size: 15, color: Theme.gold, minScale: 0.6)
                    Sprite("ic_gems").frame(width: 26, height: 26)
                }
                .padding(.horizontal, 14).padding(.vertical, 2)
                .frame(maxWidth: width - 40)
                .background(Stretch("panel_tooltip", corner: 0.4))
            }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(col), spacing: 8), count: 3), spacing: 8) {
                ForEach(1...6, id: \.self) { i in
                    gemTile(i, width: col)
                }
                if Game.miniGamesLive && s.level >= MiniGames.minLevel {
                    eventTile("brushes_s", art: "brush_jar", width: col)
                    eventTile("brushes_l", art: "brush_chest", width: col)
                    eventTile("album_bundle", art: "pack_3", width: col)
                }
            }
            if odds { PackOddsList() }
        }
    }

    /// Brushes and album packs: every event reward can also be bought.
    private func eventTile(_ id: String, art: String, width: CGFloat) -> some View {
        VStack(spacing: 2) {
            Sprite(art).frame(width: width * 0.55, height: width * 0.5)
            // packs with many contents (album bundle) step down in size instead of spilling out
            ViewThatFits(in: .horizontal) {
                ProductChips(id: id, size: 18)
                ProductChips(id: id, size: 14)
                ProductChips(id: id, size: 11)
            }
            .frame(maxWidth: width - 8)
            PriceButton(id: id, size: 13, skin: "btn_green")
        }
        .frame(width: width)
        .padding(.vertical, 6)
        .background(Stretch("panel_paper", corner: 0.25))
        .overlay(alignment: .topTrailing) {
            if id == "album_bundle" { OddsInfoButton(on: $odds, size: 22).padding(3) }
        }
    }

    private var starterOpen: Bool {
        guard let first = store.state.offerShownAt["starter_first"] else { return store.state.level >= 3 }
        return Date() < first.addingTimeInterval(Shop.starterWindow)
    }

    private var starterRow: some View {
        HStack(spacing: 8) {
            Sprite("offer_starter").frame(width: 70, height: 70)
            VStack(alignment: .leading, spacing: 4) {
                Outlined(text: L10n.t("offer.starter.t"), size: 16)
                ProductChips(id: "starter", size: width < 400 ? 16 : 22)
                if let first = store.state.offerShownAt["starter_first"] {
                    CountdownPill(ends: first.addingTimeInterval(Shop.starterWindow))
                }
            }
            .layoutPriority(0)
            Spacer(minLength: 0)
            PriceButton(id: "starter", size: 15, skin: "btn_orange")
                .fixedSize()
                .layoutPriority(1)
        }
        .padding(8)
        .frame(maxWidth: width - 36)
        .background(Stretch("panel_paper", corner: 0.25))
        .onAppear { if store.state.offerShownAt["starter_first"] == nil { store.markShown(.starter) } }
    }

    private var ladderRow: some View {
        HStack(spacing: 8) {
            // r11: with only a width the picture collapsed to nothing next to a one-line title (EN); fixed box
            Sprite("ladder_header").frame(width: 76, height: 36).clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 4) {
                Outlined(text: L10n.t("ladder.title"), size: 16)
                Text(L10n.t("ladder.step", store.state.ladderStep + 1, Game.ladderSteps))
                    .font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.75))
            }
            Spacer(minLength: 0)
            ArtButton(title: L10n.t("ladder.open"), skin: "btn_orange", size: 15) {
                store.present(.ladder)
            }
            .fixedSize()
        }
        .padding(8)
        .background(Stretch("panel_paper", corner: 0.25))
    }

    private var onePlusRow: some View {
        let g = store.game
        return HStack(spacing: 8) {
            Sprite("offer_oneplus").frame(width: 76, height: 40)
            VStack(alignment: .leading, spacing: 4) {
                Outlined(text: L10n.t("oneplus.title"), size: 16)
                HStack(spacing: 3) {
                    ForEach(Array(Game.onePlusRewards.enumerated()), id: \.offset) { _, r in
                        Sprite(OrderCard.icon(r)).frame(width: 22, height: 22)
                        if let n = OrderCard.amount(r) { Outlined(text: "\(n)", size: 12) }
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
            }
            Spacer(minLength: 0)
            if g.onePlusFreeReady {
                ArtButton(title: L10n.t("oneplus.free"), skin: "btn_green", size: 15) { store.claimOnePlus() }
                    .fixedSize()
            } else if g.onePlusWaiting {
                Text(L10n.t("oneplus.tomorrow"))
                    .font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.75))
                    .multilineTextAlignment(.trailing).frame(width: 96)
            } else {
                PriceButton(id: "one_plus", size: 15, skin: "btn_purple").fixedSize()
            }
        }
        .padding(8)
        .background(Stretch("panel_paper", corner: 0.25))
    }

    private var piggyRow: some View {
        let g = store.state.piggyGems
        let stage = g >= Shop.piggyMax ? 2 : (g >= Shop.piggyMin ? 1 : 0)
        return HStack(spacing: 8) {
            Sprite("piggy_\(stage)").frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 4) {
                Outlined(text: L10n.t("shop.piggy"), size: 16)
                HStack(spacing: 3) {
                    Sprite("ic_gem").frame(width: 18, height: 18)
                    Outlined(text: "\(g) / \(Shop.piggyMax)", size: 14)
                }
            }
            Spacer(minLength: 0)
            if store.game.canBreakPiggy {
                PriceButton(id: "piggy", size: 15, skin: "btn_purple")
            } else {
                Text(L10n.t("shop.piggyMin", Shop.piggyMin))
                    .font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.7))
                    .multilineTextAlignment(.trailing)
                    .frame(width: 96)
            }
        }
        .padding(8)
        .background(Stretch("panel_paper", corner: 0.25))
    }

    private func gemTile(_ i: Int, width: CGFloat) -> some View {
        let id = "gems_\(i)"
        let p = Shop.product(id)!
        let double = !store.state.firstPurchaseDone
        return VStack(spacing: 2) {
            Sprite("shop_gems_\(i - 1)").frame(width: width * 0.72, height: width * 0.6)
            Outlined(text: L10n.num(double ? p.gems * 2 : p.gems), size: 17)
            if double {
                // the usual amount, struck through: the doubling is a first-purchase gift, not the price
                Text(L10n.num(p.gems)).font(Theme.num(11)).foregroundColor(Theme.ink.opacity(0.6))
                    .strikethrough(true, color: Theme.ink.opacity(0.6))
                    .lineLimit(1)
            }
            PriceButton(id: id, size: 14)
        }
        .padding(.vertical, 6)
        .frame(width: width)
        .background(Stretch("panel_paper", corner: 0.25))
        .overlay(alignment: .top) {
            // r11: how much more a bigger pack gives per unit of money than the smallest one (store prices)
            let extra = Purchases.shared.extraValue(id, gems: p.gems, baseId: "gems_1", baseGems: Shop.product("gems_1")?.gems ?? 0)
            if extra >= 5 {
                ZStack {
                    Sprite("tag_ribbon_gold")
                    Outlined(text: "+\(extra)%", size: 11, minScale: 0.7).offset(y: -2)
                }
                .frame(width: min(74, width * 0.7), height: 26)
                .offset(y: -7)
                .environment(\.layoutDirection, .leftToRight)
            }
        }
    }
}

/// A full-screen offer card for one reason.
struct OfferPopup: View {
    @ObservedObject var store: GameStore
    let reason: Offer.Reason
    let width: CGFloat
    @State private var shown = false
    @State private var odds = false

    var body: some View {
        let id = OfferPopup.product(reason)
        PopupCard(title: L10n.t(OfferPopup.titleKey(reason)), width: width, close: { store.overlay = nil }) {
            if odds {
                PackOddsList()
            } else {
                Sprite(OfferPopup.picture(reason, piggy: store.state.piggyGems))
                    .frame(height: 130)
                    .scaleEffect(shown ? 1 : 0.6)
                    .overlay(alignment: .topTrailing) {
                        if OfferPopup.random(reason) { OddsInfoButton(on: $odds) }
                    }
            }
            if odds { OddsInfoButton(on: $odds) }
            Text(reason == .albumFinal ? L10n.t("offer.album", Album.month(Date()).daysLeft + 1) : L10n.t(OfferPopup.lineKey(reason)))
                .font(Theme.font(15)).foregroundColor(Theme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if reason == .piggyFull {
                HStack(spacing: 3) {
                    Sprite("ic_gems").frame(width: 34, height: 34)
                    Outlined(text: "+\(store.state.piggyGems)", size: 20)
                }
            } else {
                ProductChips(id: id, size: 40)
                ProductNotes(id: id)
            }
            if reason == .starter, let ends = store.state.offerShownAt["starter_first"] {
                CountdownPill(ends: ends.addingTimeInterval(Shop.starterWindow))
            }
            PriceButton(id: id, size: 20, skin: "btn_orange")
        }
        .onAppear {
            store.markShown(reason)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) { shown = true }
        }
    }

    /// Offers that sell random cards: the odds must be one tap away where they are bought.
    static func random(_ r: Offer.Reason) -> Bool { r == .albumOneAway || r == .albumFinal }

    static func product(_ r: Offer.Reason) -> String {
        switch r {
        case .starter: return "starter"
        case .rescue: return "rescue"
        case .chapterAlmost: return "chapter_push"
        case .levelAlmost: return "level_push"
        case .piggyFull: return "piggy"
        case .raceAlmost: return "race_push"
        case .albumOneAway: return "joker"
        case .albumFinal: return "pack_diamond"
        default: return "gems_2"
        }
    }

    static func titleKey(_ r: Offer.Reason) -> String {
        switch r {
        case .starter: return "offer.starter.t"
        case .rescue: return "offer.rescue.t"
        case .chapterAlmost: return "offer.chapter.t"
        case .levelAlmost: return "offer.level.t"
        case .piggyFull: return "shop.piggy"
        case .raceAlmost: return "offer.race.t"
        case .albumOneAway: return "offer.joker.t"
        case .albumFinal: return "offer.album.t"
        default: return "shop.title"
        }
    }

    static func lineKey(_ r: Offer.Reason) -> String {
        switch r {
        case .starter: return "offer.starter"
        case .rescue: return "offer.rescue"
        case .chapterAlmost: return "offer.chapter"
        case .levelAlmost: return "offer.level"
        case .piggyFull: return "offer.piggy"
        case .raceAlmost: return "offer.race"
        case .albumOneAway: return "offer.joker"
        case .albumFinal: return "offer.album"
        default: return "shop.title"
        }
    }

    static func picture(_ r: Offer.Reason, piggy: Int) -> String {
        switch r {
        case .starter: return "offer_starter"
        case .rescue: return "offer_rescue"
        case .chapterAlmost: return "plum_pointing"
        case .levelAlmost: return "plum_cheer"
        case .piggyFull: return "offer_piggy"
        case .raceAlmost: return "racepush_chest"
        case .albumOneAway: return "offer_joker"
        case .albumFinal: return "offer_album_bundle"
        default: return "shop_gems_3"
        }
    }
}

/// Compact offer strip inside the energy popup: the "so close" moment.
struct OfferBanner: View {
    @ObservedObject var store: GameStore
    let reason: Offer.Reason
    @Environment(\.layoutDirection) private var dir

    var body: some View {
        let id = OfferPopup.product(reason)
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Outlined(text: L10n.t(OfferPopup.titleKey(reason)), size: 15)
                    .padding(.leading, dir == .leftToRight ? 20 : 0)   // room for the corner tag
                ProductChips(id: id, size: 26)
            }
            Spacer(minLength: 0)
            PriceButton(id: id, size: 15, skin: "btn_orange")
        }
        .padding(8)
        .background(Stretch("panel_paper", corner: 0.25))
        .overlay {
            // the ribbon is painted for the left corner: it stays there in Arabic too, where the
            // title starts on the right (r10: it covered the first letters)
            Sprite("tag_corner").frame(width: 34, height: 34).offset(x: -6, y: -6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .environment(\.layoutDirection, .leftToRight)
                .allowsHitTesting(false)
        }
        .onAppear { store.markShown(reason) }
    }
}

struct CountdownPill: View {
    let ends: Date
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let s = max(0, Int(ends.timeIntervalSince(ctx.date)))
            HStack(spacing: 4) {
                Sprite("ic_timer").frame(width: 20, height: 20)
                Outlined(text: String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60), size: 14)
            }
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(Stretch("panel_tooltip", corner: 0.4))
        }
    }
}

/// Round «i» that flips to the honest odds and back (same look as in the album).
struct OddsInfoButton: View {
    @Binding var on: Bool
    var size: CGFloat = 28
    var body: some View {
        Button { Sound.play(.click); withAnimation(.easeInOut(duration: 0.2)) { on.toggle() } } label: {
            Sprite(on ? "btn_back" : "ic_info").frame(width: size, height: size)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(L10n.t("album.odds.t"))
    }
}
