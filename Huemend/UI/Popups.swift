//
//  Popups.swift
//  Level up, out of energy ("almost there" rescue: gems or a video), new chain, chapter story,
//  settings (pause) and storage. Own panels from the art set, no system alerts.
//

import SwiftUI
import HueCore

struct PopupHost: View {
    /// Height of the window: tall popups tighten on small phones (iPhone SE).
    static var screenH: CGFloat = 800
    static var compact: Bool { screenH < 720 }
    /// How much the cards are blown up on a big screen: tall scrolling cards divide their height by it.
    static var scale: CGFloat = 1
    @ObservedObject var store: GameStore
    let overlay: Overlay
    let width: CGFloat
    @Binding var selected: Int?

    var body: some View {
        switch overlay {
        case .levelUp(let lvl): LevelUpPopup(store: store, level: lvl, width: width)
        case .noEnergy: EnergyPopup(store: store, width: width)
        case .chain(let id): ChainPopup(store: store, chain: id, width: width)
        case .chapter(let loc, let finale): ChapterPopup(store: store, loc: loc, finale: finale, width: width)
        case .settings: SettingsPopup(store: store, width: width)
        case .storage: StoragePopup(store: store, width: width, selected: $selected)
        case .shop: ShopPopup(store: store, width: width)
        case .offer(let r): OfferPopup(store: store, reason: r, width: width)
        case .daily: DailyPopup(store: store, width: width)
        case .race: RacePopup(store: store, clock: store.clock, width: width)
        case .raceChest(let step): RaceChestPopup(store: store, step: step, width: width)
        case .miniGame: MiniGamePopup(store: store, width: width)
        case .album(let set): AlbumPopup(store: store, width: width, openSet: set)
        case .marathon: MarathonPopup(store: store, clock: store.clock, width: width)
        case .winter: WinterPopup(store: store, clock: store.clock, width: width)
        case .workshops: EmptyView()
        case .fountain: FountainPopup(store: store, width: width)
        case .wardrobe: WardrobePopup(store: store, width: width)
        case .studio: EmptyView()
        case .gallery: GalleryPopup(store: store, width: width)
        case .lottery: LotteryPopup(store: store, width: width)
        case .calendar: CalendarPopup(store: store, width: width)
        case .ladder: LadderPopup(store: store, clock: store.clock, width: width)
        }
    }
}

/// Parchment card with a ribbon title and a close button.
struct PopupCard<Content: View>: View {
    let title: String
    let width: CGFloat
    var close: (() -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 10) {
            Outlined(text: title, size: 24)
                .padding(.horizontal, 24).padding(.vertical, 6)
                .frame(maxWidth: width - 96)
                .background(Stretch("btn_purple", corner: 0.3))
                .offset(y: -18)
                .padding(.bottom, -18)
            content()
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 18)
        .frame(width: width)
        .background(Stretch("panel", corner: 0.22))
        .overlay(alignment: .topTrailing) {
            if let close {
                Button { Sound.play(.click); close() } label: {
                    Sprite("btn_close").frame(width: 40, height: 40)
                }
                .accessibilityLabel(L10n.t("btn.close"))
                .buttonStyle(Squish())
                .offset(x: 2, y: -8)
            }
        }
    }
}

struct LevelUpPopup: View {
    @ObservedObject var store: GameStore
    @ObservedObject var ads = Ads.shared
    let level: Int
    let width: CGFloat
    @State private var shown = false

    var body: some View {
        PopupCard(title: L10n.t("lvl.up", level), width: width) {
            ZStack {
                // r11: the same "moment" as the lucky jar: turning rays, a splash, prizes hopping in
                PrizeRays(size: 250)
                HaloGlow(size: 190)
                BurstPop(trigger: shown ? 1 : 0, size: 210)
                Twinkles(size: 170)
                Sprite("plum_cheer").frame(height: 150)
                    .scaleEffect(shown ? 1 : 0.5)
                    .rotationEffect(.degrees(shown ? 0 : -12))
            }
            .frame(width: width - 40, height: 160)
            .clipped()
            RewardBurst(items: RewardBurst.items([.energy(store.game.balance.levelUpEnergy), .gems(store.game.balance.levelUpGems),
                                                  .chest(.energy, 0)]), tile: 60, delay: 0.35)
            // what this level opens: one icon per new feature, so a level means something
            let fresh = Self.unlocks(level, store.game)
            if !fresh.isEmpty {
                VStack(spacing: 4) {
                    Outlined(text: L10n.t("lvl.new"), size: 15, color: Theme.gold)
                    HStack(spacing: 10) {
                        ForEach(fresh, id: \.self) { k in
                            VStack(spacing: 2) {
                                Sprite(k.icon).frame(width: 44, height: 44)
                                Text(L10n.t(k.title)).font(Theme.font(11)).foregroundColor(Theme.ink)
                                    .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.7)
                                    .frame(width: 70)
                            }
                            .scaleEffect(shown ? 1 : 0.3)
                        }
                    }
                }
                .padding(8)
                .background(Stretch("panel_paper", corner: 0.25))
            }
            if ads.ready {
                // a free second helping of energy for a video: the happy moment, not the stuck one
                ArtButton(title: L10n.t("lvl.double"), skin: "btn_blue", icon: "ic_video", size: 17) { store.adLevelDouble() }
            }
            ArtButton(title: L10n.t("btn.great"), skin: "btn_green", size: 20) {
                store.overlay = nil
                store.flyToHUD(energy: true, coins: false, gems: true)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { store.offerAfterHappyMoment() }
            }
        }
        .onAppear { withAnimation(.spring(response: 0.5, dampingFraction: 0.45)) { shown = true } }
    }

    struct Unlock: Hashable { let icon: String; let title: String }

    /// Features that open exactly at this level (same constants the game checks).
    static func unlocks(_ level: Int, _ g: Game) -> [Unlock] {
        var r: [Unlock] = []
        func add(_ l: Int, _ icon: String, _ title: String) { if l == level { r.append(Unlock(icon: icon, title: title)) } }
        add(Game.calendarLevel, "ic_gift", "cal.title")
        if Game.miniGamesLive { add(MiniGames.minLevel, "brush_1", "mg.wheel") }
        add(Race.minLevel, "race_chest_3", "race.title")
        add(MiniGames.albumLevel, "ui_album", "album.title")
        add(g.balance.marathonLevel, "chest_energy_1", "marathon.title")
        add(Lottery.minLevel, "lottery_jar", "lottery.title")
        add(Fountain.minLevel, "fountain_0", "fountain.title")
        add(Workshops.minLevel, "workshop_willow_0", "ws.title")
        add(Studio.minLevel, "paint_jar_0", "studio.title")
        add(Wardrobe.minLevel, "outfit_willow_1", "wardrobe.title")
        for (mult, l) in g.balance.boostLevels where l == level { r.append(Unlock(icon: "icon_boost", title: "boost.x\(mult)")) }
        return Array(r.prefix(3))
    }
}

struct EnergyPopup: View {
    @ObservedObject var store: GameStore
    @ObservedObject var ads = Ads.shared
    let width: CGFloat
    @State private var offer: Offer.Reason?

    var body: some View {
        PopupCard(title: L10n.t("energy.title"), width: width, close: { store.overlay = nil }) {
            if let r = offer {
                OfferBanner(store: store, reason: r)
            }
            HStack(spacing: 8) {
                Sprite("plum_sad").frame(width: 80, height: 80)
                Text(store.state.energy < 1 && !store.game.almostDoneOrders.isEmpty ? L10n.t("energy.empty") : L10n.t("energy.more"))
                    .font(Theme.font(15)).foregroundColor(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                ForEach(Array(Shop.energyForGems.enumerated()), id: \.offset) { i, p in
                    Button { store.buyEnergy(i) } label: {
                        VStack(spacing: 2) {
                            Sprite(i == 0 ? "ic_energy" : (i == 1 ? "chest_energy_1" : "chest_energy_2")).frame(width: 52, height: 52)
                            Outlined(text: "+\(p.energy)", size: 17)
                            HStack(spacing: 2) {
                                Sprite("ic_gem").frame(width: 16, height: 16)
                                Outlined(text: "\(p.gems)", size: 15)
                            }
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Stretch(store.state.gems >= p.gems ? "btn_green" : "btn_grey"))
                        }
                        .padding(6)
                        .frame(maxWidth: .infinity)
                        .background(Stretch("panel_paper", corner: 0.25))
                    }
                    .buttonStyle(Squish())
                }
            }
            HStack(spacing: 8) {
                if let price = store.game.coinEnergyPrice {
                    // coins finally buy something: +50 energy, up to 3 times a day, price doubles
                    Button { store.buyEnergyForCoins() } label: {
                        HStack(spacing: 4) {
                            Sprite("ic_energy").frame(width: 22, height: 22)
                            Outlined(text: "+\(Market.coinEnergy)", size: 15)
                            Sprite("ic_coin").frame(width: 18, height: 18)
                            Outlined(text: L10n.num(price), size: 15)
                        }
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Stretch(store.state.coins >= price ? "btn_orange" : "btn_grey"))
                    }
                    .buttonStyle(Squish())
                }
                if ads.ready && store.game.adEnergyLeft > 0 {
                    ArtButton(title: L10n.t("energy.ad"), skin: "btn_blue", icon: "ic_ticket", size: 17) { store.adEnergy() }
                }
            }
            if let t = store.game.nextEnergyIn, t <= 3600, store.state.energy < store.game.balance.energyMax {
                Text(L10n.t("energy.next", Int(t.rounded(.up)))).font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.7))
            }
        }
        .onAppear {
            if offer == nil { offer = store.currentOffer([.rescue, .levelAlmost, .chapterAlmost, .starter]) }
        }
    }
}

struct ChainPopup: View {
    @ObservedObject var store: GameStore
    let chain: String
    let width: CGFloat
    var body: some View {
        PopupCard(title: L10n.t("chain.new"), width: width) {
            Sprite("gen_\(chain)_0").frame(height: 130)
            Outlined(text: L10n.t("chain.\(chain)"), size: 22)
            HStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { t in Sprite("\(chain)_\(t)").frame(width: 40, height: 40) }
            }
            ArtButton(title: L10n.t("btn.great"), skin: "btn_green", size: 20) { store.overlay = nil }
        }
    }
}

struct ChapterPopup: View {
    @ObservedObject var store: GameStore
    let loc: String
    let finale: Bool
    let width: CGFloat
    var body: some View {
        let lines = Story.chapterLines(loc)
        PopupCard(title: L10n.t("loc.\(loc)"), width: width) {
            ZStack {
                // the finale has its own painting: Plum and the villager celebrating the restored place
                if finale, let img = Art.ui("finale_\(loc)") {
                    // r11: the paintings are tall (9:16) with the heroes in the lower middle. The window is as
                    // tall as the screen allows and centred on them: the old bottom-aligned crop cut heads off.
                    let w = width - 32
                    let full = w * img.size.height / max(1, img.size.width)
                    let h = min(full, PopupHost.compact ? 250 : 340)
                    let shift = min((full - h) / 2, max(-(full - h) / 2, (0.62 - 0.5) * full))
                    Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                        .frame(width: w, height: full)
                        .offset(y: -shift)
                        .frame(width: w, height: h).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityHidden(true)
                } else {
                    if let img = Art.ui("loc_\(loc)") {
                        Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                            .frame(width: width - 32, height: 150).clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    Sprite(loc == "lighthouse" ? "gloom_peek" : "plum_thinking").frame(height: 120).offset(x: (width - 32) * 0.28, y: 20)
                }
            }
            Text(L10n.t(finale ? lines.finale : lines.clue))
                .font(Theme.font(16)).foregroundColor(Theme.ink).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            ArtButton(title: L10n.t(finale ? "btn.next" : "btn.great"), skin: "btn_green", size: 20) {
                store.overlay = nil
                if finale { withAnimation { store.screen = .board } }
            }
        }
    }
}

struct SettingsPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @AppStorage("opt.musicOff") private var musicOff = false
    @AppStorage("opt.sfxOff") private var sfxOff = false
    @AppStorage("opt.hapticsOff") private var hapticsOff = false

    var body: some View {
        PopupCard(title: L10n.t("settings.title"), width: width, close: { store.overlay = nil }) {
            Sprite("plum_sleep").frame(height: 110)
            toggle(L10n.t("settings.music"), on: !musicOff) {
                musicOff.toggle()
                musicOff ? Sound.stopMusic() : Sound.playMusic()
            }
            toggle(L10n.t("settings.sfx"), on: !sfxOff) { sfxOff.toggle() }
            toggle(L10n.t("settings.haptics"), on: !hapticsOff) { hapticsOff.toggle() }
            HStack(spacing: 8) {
                ArtButton(title: L10n.t("settings.support"), skin: "btn_blue", size: 15) {
                    UIPasteboard.general.string = "dawnwell.app+huemend@gmail.com"
                    if let url = URL(string: "mailto:dawnwell.app%2Bhuemend@gmail.com?subject=Huemend") { UIApplication.shared.open(url) }
                }
                ArtButton(title: L10n.t("settings.restore"), skin: "btn_purple", size: 15) {
                    Purchases.shared.restore()
                }
            }
            ArtButton(title: L10n.t("btn.resume"), skin: "btn_green", size: 20) { store.overlay = nil }
            HStack(spacing: 10) {
                if Consent.privacyOptionsRequired {
                    Button { Consent.presentPrivacyOptions() } label: {
                        Text(L10n.t("settings.ads")).font(Theme.font(12)).underline().foregroundColor(Theme.ink.opacity(0.75))
                    }
                }
                Button {
                    if let url = URL(string: "https://baturinigor.github.io/huemend/privacy.html") { UIApplication.shared.open(url) }
                } label: {
                    Text(L10n.t("settings.privacy")).font(Theme.font(12)).underline().foregroundColor(Theme.ink.opacity(0.75))
                }
                Text("© 2026 Igor Baturin").font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.6))
            }
            Text("Music: YannZ (CC BY 4.0) · Sounds: bart (CC BY 3.0), spuispuin (CC BY 4.0), Kenney, rubberduck (CC0)").font(Theme.font(11))
                .foregroundColor(Theme.ink.opacity(0.55)).multilineTextAlignment(.center)
        }
    }

    private func toggle(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button { Sound.play(.click); action() } label: {
            HStack {
                Text(title).font(Theme.font(17)).foregroundColor(Theme.ink)
                Spacer()
                Outlined(text: on ? L10n.t("on") : L10n.t("off"), size: 15)
                    .frame(width: 70, height: 32)
                    .background(Stretch(on ? "btn_green" : "btn_grey"))
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Stretch("panel_paper", corner: 0.25))
        }
        .buttonStyle(Squish())
    }
}

struct StoragePopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @Binding var selected: Int?

    var body: some View {
        let s = store.state
        let n = 4
        let w = (width - 32 - CGFloat(n - 1) * 8) / CGFloat(n)
        PopupCard(title: L10n.t("storage.title"), width: width, close: { store.overlay = nil }) {
            Text(L10n.t("storage.hint")).font(Theme.font(13)).foregroundColor(Theme.ink.opacity(0.8))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(w), spacing: 8), count: n), spacing: 8) {
                ForEach(0..<s.storageSize, id: \.self) { i in
                    Button {
                        if i < s.storage.count { store.retrieve(i) }
                    } label: {
                        ZStack {
                            Sprite("tile_slot")
                            if i < s.storage.count, let name = Art.pieceName(s.storage[i]) {
                                Sprite(name).padding(w * 0.12)
                            }
                        }
                        .frame(width: w, height: w)
                    }
                    .buttonStyle(Squish())
                }
            }
            if let c = selected, let p = s.cells[c], p.isMovable, s.storage.count < s.storageSize {
                ArtButton(title: L10n.t("storage.put"), skin: "btn_blue", size: 17) { store.store(c); selected = nil }
            }
            if let cost = store.game.storageSlotCost {
                let coins = cost.currency == .coins
                let can = coins ? s.coins >= cost.price : s.gems >= cost.price
                ArtButton(title: L10n.t("storage.buy") + "  \(L10n.num(cost.price, shortFrom: 10_000))", skin: can ? "btn_orange" : "btn_grey",
                          icon: coins ? "ic_coin" : "ic_gem", size: 16) {
                    store.buyStorageSlot()
                }
            }
        }
    }
}

/// Three tasks of the day and a chest that grows with the streak (7 days).
struct DailyPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    /// What the chest just paid: shown as hopping tiles until the card is closed.
    @State private var won: [RewardBurst.Item] = []

    static func icon(_ k: Quest.Kind) -> String {
        switch k {
        case .merge: return "ic_star"
        case .order: return "ic_heart"
        case .spawn: return "ic_energy"
        case .chest: return "chest_coins_0"
        case .visitor: return "ic_friends"
        case .play: return "ic_ticket"
        }
    }

    var body: some View {
        let s = store.state
        let ready = store.game.canClaimQuestChest
        let streak = s.questChestClaimed ? s.questStreak : s.questStreak + 1
        PopupCard(title: L10n.t("daily.title"), width: width, close: { store.overlay = nil }) {
            VStack(spacing: 8) {
                ForEach(Array(s.quests.enumerated()), id: \.offset) { _, q in
                    HStack(spacing: 10) {
                        Sprite(Self.icon(q.kind)).frame(width: 34, height: 34)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.t("quest.\(q.kind.rawValue)", q.target))
                                .font(Theme.font(14)).foregroundColor(Theme.ink)
                                .lineLimit(2).minimumScaleFactor(0.7)
                            FillBar(id: "daily.\(q.kind.rawValue)", value: Double(min(q.progress, q.target)) / Double(max(1, q.target)),
                                    width: width - 140, height: 16, skin: q.done ? "bar_gold" : "bar_green",
                                    label: "\(min(q.progress, q.target))/\(q.target)")
                        }
                        Spacer(minLength: 0)
                        if q.done { Sprite("badge_check").frame(width: 26, height: 26).transition(.scale) }
                    }
                    .padding(8)
                    .background(Stretch("panel_paper", corner: 0.25))
                }
            }
            HStack(spacing: 4) {
                ForEach(1...7, id: \.self) { d in
                    // today's circle glows so "day 3" never sits over only 2 ticks
                    ZStack {
                        if d == streak && !s.questChestClaimed { HaloGlow(size: 30) }
                        Sprite(d <= s.questStreak || (d == streak && s.questChestClaimed) ? "badge_check" : "badge_ring")
                            .frame(width: d == streak ? 24 : 20, height: d == streak ? 24 : 20)
                    }
                    .frame(width: 24, height: 24)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            Text(L10n.t("daily.streak", min(7, streak)))
                .font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.75))
            ZStack {
                // r11: the opened chest stands on rays and its prizes hop out (it used to just swap the picture)
                if !won.isEmpty {
                    PrizeRays(size: 190)
                    HaloGlow(size: 120)
                    BurstPop(trigger: won.count, size: 150)
                }
                Sprite(s.questChestClaimed ? "rchest_\(min(3, streak / 2))_open" : "rchest_\(min(3, streak / 2))")
                    .frame(width: 86, height: 86)
                    .scaleEffect(ready && store.idleBeat % 2 == 0 ? 1.08 : 1)
                    .rotationEffect(.degrees(ready && store.idleBeat % 2 == 0 ? -4 : 0))
                    .animation(.spring(response: 0.35, dampingFraction: 0.35), value: store.idleBeat)
            }
            .frame(width: width - 40, height: 92)
            .clipped()
            if !won.isEmpty {
                RewardBurst(items: won, tile: 50, delay: 0.15)
                ArtButton(title: L10n.t("btn.great"), skin: "btn_green", size: 18) {
                    store.overlay = nil
                    store.flyToHUD(energy: true, coins: false, gems: true)
                }
            } else if s.questChestClaimed {
                Text(L10n.t("daily.tomorrow")).font(Theme.font(13)).foregroundColor(Theme.ink)
                    .multilineTextAlignment(.center)
            } else {
                let left = s.quests.filter { !$0.done }.count
                ArtButton(title: ready || left == 0 ? L10n.t("daily.open") : L10n.t("daily.left", left),
                          skin: ready ? "btn_green" : "btn_grey", size: ready ? 18 : 15) {
                    let got = store.claimDaily()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { won = got }
                }
                .disabled(!ready)
            }
        }
    }
}
