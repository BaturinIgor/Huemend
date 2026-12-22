//
//  AlbumViews.swift
//  Card album of the month: 12 set covers, a set page of 9 cards, packs that open with a flip,
//  jokers for a missing card and duplicate stars traded for packs.
//  Card pictures are game art: chain items, villagers, Plum's skins and golden top tiers.
//

import SwiftUI
import HueCore

enum AlbumUI {
    static let chains = ["flower", "bake", "fruit", "wood", "gem", "tea", "sea", "star"]
    static let villagers = ["bun", "toby", "mira", "gus", "plume", "brick", "pip", "willow"]
    static let skins = ["chef", "pirate", "princess", "astronaut", "detective", "royal", "painter_diamond", "jackpot", "album"]

    /// Picture of card `c` of set `s`.
    static func picture(set s: Int, card c: Int) -> String {
        switch s {
        case 0..<8: return "\(chains[s])_\(c)"
        case 8: return c < 8 ? "vil_\(villagers[c])_master" : "plum_master"
        case 9: return "plum_skin_\(skins[c])"
        case 10: return "paint_\(c)"
        default: return "\((chains + ["paint"])[c])_9"
        }
    }

    /// Event treasures (sapphire / diamond): placeholder pictures from game art until Igor's own cards arrive.
    static let treasurePictures = ["rainbow_drop", "chest_gems_2", "pinata", "gift_3", "gloom_rainbow", "plum_skin_jackpot"]
    static func treasurePicture(_ id: String) -> String {
        let i = Int(id.dropFirst()) ?? 0
        if let custom = Art.ui("treasure_card_\(i)") { _ = custom; return "treasure_card_\(i)" }
        return treasurePictures[min(i, treasurePictures.count - 1)]
    }
    static let treasureSet = 99

    static func parse(_ id: String) -> (set: Int, card: Int) {
        let p = id.dropFirst().split(separator: "c")
        return (Int(p.first ?? "0") ?? 0, Int(p.last ?? "0") ?? 0)
    }
}

/// One card: frame by stars, the picture, or a grey shadow of it while missing.
struct CardView: View {
    let set: Int
    let card: Int
    let owned: Int
    let size: CGFloat
    var isNew = false

    var body: some View {
        let stars = Album.stars(set: set, card: card)
        ZStack {
            Sprite("card_frame_\(stars - 1)")
            Sprite(AlbumUI.picture(set: set, card: card))
                .frame(width: size * 0.62, height: size * 0.62)
                .saturation(owned > 0 ? 1 : 0)
                .brightness(owned > 0 ? 0 : -0.25)
                .opacity(owned > 0 ? 1 : 0.45)
            if owned > 1 {
                Outlined(text: "×\(owned)", size: size * 0.16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(size * 0.1)
            }
            if isNew {
                Outlined(text: L10n.t("album.new"), size: size * 0.15, color: Theme.gold)
                    .padding(.horizontal, 6)
                    .background(Stretch("ribbon_flat", corner: 0.3))
                    .frame(maxHeight: .infinity, alignment: .top)
                    .offset(y: -size * 0.06)
            }
        }
        .frame(width: size * 0.72, height: size)
    }
}

/// An event treasure: gold frame tinted sapphire or diamond, a running shine, the picture greyed while missing.
struct TreasureCardView: View {
    @ObservedObject var store: GameStore
    let id: String
    let owned: Int
    let size: CGFloat
    var isNew = false

    var body: some View {
        let diamond = Album.rarity(ofTreasure: id) == .diamond
        ZStack {
            Sprite(Art.ui("card_frame_treasure_\(diamond ? 1 : 0)") != nil ? "card_frame_treasure_\(diamond ? 1 : 0)" : "card_frame_4")
                .hueRotation(.degrees(Art.ui("card_frame_treasure_0") != nil ? 0 : (diamond ? 150 : 175)))
                .saturation(diamond && Art.ui("card_frame_treasure_1") == nil ? 0.35 : 1)
                .brightness(diamond && Art.ui("card_frame_treasure_1") == nil ? 0.12 : 0)
            Sprite(AlbumUI.treasurePicture(id))
                .frame(width: size * 0.58, height: size * 0.58)
                .saturation(owned > 0 ? 1 : 0)
                .brightness(owned > 0 ? 0 : -0.25)
                .opacity(owned > 0 ? 1 : 0.45)
            Outlined(text: L10n.t(diamond ? "treasure.diamond" : "treasure.sapphire"), size: size * 0.11,
                     color: diamond ? .white : Color(red: 0.55, green: 0.8, blue: 1))
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, size * 0.07)
                .padding(.horizontal, size * 0.08)
            if owned > 1 {
                Outlined(text: "×\(owned)", size: size * 0.15)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(size * 0.08)
            }
            if isNew {
                Outlined(text: L10n.t("album.new"), size: size * 0.15, color: Theme.gold)
                    .padding(.horizontal, 6)
                    .background(Stretch("ribbon_flat", corner: 0.3))
                    .frame(maxHeight: .infinity, alignment: .top)
                    .offset(y: -size * 0.06)
            }
        }
        .frame(width: size * 0.72, height: size)
        .overlay(Shine(beat: store.idleBeat).padding(size * 0.03))
    }
}

/// HUD button: the album book with a dot while a pack waits.
struct AlbumButton: View {
    @ObservedObject var store: GameStore
    @State private var bounce: CGFloat = 1

    var body: some View {
        let packs = store.state.packs.values.reduce(0, +)
        Button { Sound.play(.click); store.present(.album(nil)) } label: {
            Sprite("ui_album").frame(width: 30, height: 22)
                .frame(width: 36, height: 36)
                .background(Stretch("btn_round_ring"))
                .overlay(alignment: .topTrailing) {
                    if packs > 0 {
                        Outlined(text: "\(packs)", size: 12)
                            .frame(width: 16, height: 16)
                            .background(Sprite("badge_dot"))
                            .offset(x: 4, y: -4)
                    }
                }
        }
        .buttonStyle(Squish())
        .scaleEffect(bounce)
        .onChange(of: store.hudBump["album"] ?? 0) { _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { bounce = 1.4 }
            DispatchQueue.main.async { withAnimation(.spring(response: 0.35, dampingFraction: 0.35)) { bounce = 1 } }
        }
        .hudAnchor("album")
        .accessibilityLabel(L10n.t("album.title"))
    }
}

struct AlbumPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @State var openSet: Int?
    @State private var opened: [CardDrop] = []
    @State private var openedKind: PackKind?
    @State private var flipped = 0
    @State private var showOdds = false
    @State private var treasureOpen = false
    @State private var howTo: String?

    var body: some View {
        let s = store.state
        let inner = width - 48
        let done = (0..<Album.sets).filter { store.game.setProgress($0) == Album.cardsPerSet }.count
        PopupCard(title: L10n.t("album.title"), width: width, close: { store.overlay = nil }) {
            VStack(spacing: 8) {
                if let k = openedKind {
                    packReveal(kind: k, inner: inner)
                } else if openSet == AlbumUI.treasureSet {
                    treasurePage(inner: inner)
                } else if let set = openSet {
                    setPage(set, inner: inner)
                } else {
                    HStack(spacing: 6) {
                        Outlined(text: L10n.t("album.sets", done), size: 15)
                        Spacer(minLength: 0)
                        Text(L10n.t("album.days", store.game.albumDaysLeft + 1))
                            .font(Theme.font(12)).foregroundColor(Theme.ink)
                        Button { Sound.play(.click); withAnimation(.easeInOut(duration: 0.2)) { showOdds.toggle() } } label: {
                            Sprite(showOdds ? "btn_back" : "ic_info").frame(width: 26, height: 26)
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(L10n.t("album.odds.t"))
                    }
                    packRow(inner: inner)
                    if showOdds { oddsList } else { coversGrid(inner: inner, s: s) }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Autoplay.playNotice)) { _ in
            if let k = PackKind.allCases.first(where: { (store.state.packs[$0.rawValue] ?? 0) > 0 }) { open(k) }
        }
    }

    private var oddsList: some View { PackOddsList() }

    @ViewBuilder
    private func coversGrid(inner: CGFloat, s: GameState) -> some View {
                    let cw = (inner - 18) / 4
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(cw), spacing: 6), count: 4), spacing: 6) {
                        ForEach(0..<Album.sets, id: \.self) { i in
                            let n = store.game.setProgress(i)
                            Button { Sound.play(.flip); withAnimation(.easeInOut(duration: 0.2)) { openSet = i } } label: {
                                VStack(spacing: 1) {
                                    Sprite(String(format: "album_cover_%02d", i + 1))
                                        .frame(width: cw, height: cw * 0.86)
                                        .saturation(n > 0 ? 1 : 0.3)
                                    Outlined(text: n == Album.cardsPerSet ? "✓" : "\(n)/9", size: 12,
                                             color: n == Album.cardsPerSet ? Theme.gold : .white)
                                }
                            }
                            .buttonStyle(Squish())
                        }
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    // Igor (Dec 21): event-only treasures, a goal of their own that never blocks the 12 sets
                    Button { Sound.play(.flip); withAnimation(.easeInOut(duration: 0.2)) { openSet = AlbumUI.treasureSet } } label: {
                        HStack(spacing: 8) {
                            HStack(spacing: -10) {
                                ForEach(Album.treasures.prefix(3), id: \.id) { t in
                                    TreasureCardView(store: store, id: t.id, owned: store.game.cardCount(t.id), size: 40)
                                }
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Outlined(text: L10n.t("treasure.title"), size: 14, color: Theme.gold)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                Text("\(store.game.treasureProgress)/\(Album.treasures.count)")
                                    .font(Theme.font(12)).foregroundColor(.white)
                            }
                            Spacer(minLength: 0)
                            Sprite("btn_back").frame(width: 22, height: 22).scaleEffect(x: -1)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.16, green: 0.2, blue: 0.42).opacity(0.92)))
                        .overlay(Shine(beat: store.idleBeat))
                    }
                    .buttonStyle(Squish())
                    HStack(spacing: 8) {
                        Text(L10n.t("album.dupes", s.dupeStars)).font(Theme.font(12)).foregroundColor(Theme.ink)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Spacer(minLength: 0)
                        let price = Album.dupeShop[.silver] ?? 40
                        ArtButton(title: L10n.t("album.buy", price), skin: "btn_purple", size: 13, enabled: s.dupeStars >= price) {
                            store.buyPackWithDupes(.silver)
                        }
                    }
    }

    private func packRow(inner: CGFloat) -> some View {
        let s = store.state
        let tp = store.game.treasurePacks
        let any = tp > 0 || PackKind.allCases.contains { (s.packs[$0.rawValue] ?? 0) > 0 }
        let pw = (inner - 30) / (tp > 0 ? 5 : 4)
        return VStack(spacing: 2) {
            HStack(spacing: 6) {
                if tp > 0 {
                    Button { openTreasure() } label: {
                        VStack(spacing: 0) {
                            Sprite(Art.ui("pack_treasure") != nil ? "pack_treasure" : "pack_3")
                                .hueRotation(.degrees(Art.ui("pack_treasure") != nil ? 0 : 175))
                                .frame(width: pw, height: pw * 0.75)
                                .overlay(Shine(beat: store.idleBeat))
                                .scaleEffect(store.idleBeat % 2 == 0 ? 1.08 : 1)
                                .animation(.spring(response: 0.35, dampingFraction: 0.45), value: store.idleBeat)
                            Outlined(text: "×\(tp)", size: 13, color: Theme.gold)
                        }
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(L10n.t("treasure.pack"))
                }
                ForEach(Array(PackKind.allCases.enumerated()), id: \.offset) { i, k in
                    let n = s.packs[k.rawValue] ?? 0
                    Button { open(k) } label: {
                        VStack(spacing: 0) {
                            Sprite("pack_\(i)").frame(width: pw, height: pw * 0.75)
                                .scaleEffect(n > 0 && store.idleBeat % 2 == 0 ? 1.06 : 1)
                                .animation(.spring(response: 0.35, dampingFraction: 0.45), value: store.idleBeat)
                            Outlined(text: "×\(n)", size: 13)
                        }
                        .opacity(n > 0 ? 1 : 0.45)
                    }
                    .buttonStyle(Squish())
                    .disabled(n == 0)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            if !any {
                Text(L10n.t("album.nopacks")).font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.7))
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
            }
        }
    }

    private func open(_ k: PackKind) {
        guard openedKind == nil else { return }  // a fast double tap opens one pack, not two
        let drops = store.openPack(k)
        guard !drops.isEmpty else { return }
        opened = drops
        flipped = 0
        withAnimation(.easeInOut(duration: 0.2)) { openedKind = k }
        for i in 0..<drops.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 + 0.28 * Double(i)) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { flipped = i + 1 }
                Sound.play(drops[i].isNew ? .sparkle : .flip, pitch: Float(i))
                if drops[i].stars >= 5 { Haptic.heavy() } else { Haptic.light() }
            }
        }
    }

    private func openTreasure() {
        guard openedKind == nil else { return }
        let drops = store.openTreasurePack()
        guard !drops.isEmpty else { return }
        opened = drops
        flipped = 0
        treasureOpen = true
        withAnimation(.easeInOut(duration: 0.2)) { openedKind = .diamond }
        for i in 0..<drops.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 + 0.35 * Double(i)) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { flipped = i + 1 }
                Sound.play(i == 0 || drops[i].isNew ? .sparkle : .flip, pitch: Float(i))
                if i == 0 { Haptic.heavy() } else { Haptic.light() }
            }
        }
    }

    /// The 6 event treasures; a tap on one shows where its pack comes from.
    private func treasurePage(inner: CGFloat) -> some View {
        let cw = min(PopupHost.compact ? 72 : 112, (inner - 16) / 3 / 0.72)
        return VStack(spacing: 6) {
            HStack {
                Button { Sound.play(.click); withAnimation(.easeInOut(duration: 0.2)) { openSet = nil; howTo = nil } } label: {
                    Sprite("btn_back").frame(width: 34, height: 34)
                }
                .buttonStyle(Squish())
                Outlined(text: L10n.t("treasure.title"), size: 17, color: Theme.gold)
                Spacer(minLength: 0)
                Outlined(text: "\(store.game.treasureProgress)/\(Album.treasures.count)", size: 15)
            }
            .environment(\.layoutDirection, .leftToRight)
            VStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { col in
                            let t = Album.treasures[row * 3 + col]
                            TreasureCardView(store: store, id: t.id, owned: store.game.cardCount(t.id), size: cw)
                                .scaleEffect(howTo == t.id ? 1.06 : 1)
                                .onTapGesture {
                                    Sound.play(.click)
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { howTo = howTo == t.id ? nil : t.id }
                                }
                        }
                    }
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            VStack(alignment: .leading, spacing: 4) {
                Outlined(text: L10n.t("treasure.how"), size: 14)
                ForEach(Array(zip(Album.treasureSources, ["race_chest_3", "ic_energy", "gift_3", "ladder_header"])), id: \.0) { key, icon in
                    HStack(spacing: 6) {
                        Sprite(Art.ui(icon) != nil ? icon : "pack_3").frame(width: 22, height: 22)
                        Text(L10n.t(key)).font(Theme.font(12)).foregroundColor(Theme.ink)
                            .lineLimit(2).minimumScaleFactor(0.75)
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(10)
            .background(Stretch("panel_paper", corner: 0.2))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.gold, lineWidth: howTo == nil ? 0 : 2))
            HStack(spacing: 6) {
                Text(L10n.t("treasure.reward")).font(Theme.font(12)).foregroundColor(Theme.ink)
                    .lineLimit(2).minimumScaleFactor(0.7)
                Sprite("ic_energy").frame(width: 18, height: 18)
                Sprite("ic_gem").frame(width: 18, height: 18)
                Sprite("rainbow_drop").frame(width: 20, height: 20)
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Stretch("panel_paper", corner: 0.3))
            .opacity(store.state.treasureClaimed ? 0.6 : 1)
        }
    }

    private func packReveal(kind: PackKind, inner: CGFloat) -> some View {
        let i = PackKind.allCases.firstIndex(of: kind) ?? 0
        let cw = min(110, (inner - 18) / 3)
        return VStack(spacing: 8) {
            Sprite(flipped == 0 ? "pack_\(i)_open1" : "pack_\(i)_open2").frame(width: 120, height: 92)
                .hueRotation(.degrees(treasureOpen ? 175 : 0))
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(cw * 0.72), spacing: 8), count: 3), spacing: 8) {
                ForEach(Array(opened.enumerated()), id: \.offset) { n, d in
                    let p = AlbumUI.parse(d.id)
                    ZStack {
                        if n < flipped, Album.rarity(ofTreasure: d.id) != nil {
                            TreasureCardView(store: store, id: d.id, owned: 1, size: cw, isNew: d.isNew)
                                .transition(.scale.combined(with: .opacity))
                        } else if n < flipped {
                            CardView(set: p.set, card: p.card, owned: 1, size: cw, isNew: d.isNew)
                                .transition(.scale.combined(with: .opacity))
                        } else {
                            Sprite("card_back").frame(width: cw * 0.72, height: cw)
                        }
                    }
                    .rotation3DEffect(.degrees(n < flipped ? 0 : 180), axis: (x: 0, y: 1, z: 0))
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            ArtButton(title: L10n.t("btn.great"), skin: "btn_green", size: 17, enabled: flipped >= opened.count) {
                withAnimation(.easeInOut(duration: 0.2)) { openedKind = nil; treasureOpen = false }
            }
        }
    }

    /// Everything a finished set pays, as shown tiles.
    private func setRewards(_ set: Int) -> [OrderReward] {
        let r = Album.setReward(set)
        var out: [OrderReward] = [.energy(r.energy), .gems(r.gems)]
        if case .chest(let k, let t) = r.chest { out.append(.chest(k, t)) }
        if let p = r.pack { out.append(.pack(p)) }
        if set >= 9 { out.append(.rainbow) }
        return out
    }

    private func setPage(_ set: Int, inner: CGFloat) -> some View {
        let s = store.state
        let r = Album.setReward(set)
        let full = store.game.setProgress(set) == Album.cardsPerSet
        let cw = min(PopupHost.compact ? 72 : 112, (inner - 16) / 3 / 0.72)
        return VStack(spacing: 6) {
            HStack {
                Button { Sound.play(.click); withAnimation(.easeInOut(duration: 0.2)) { openSet = nil } } label: {
                    Sprite("btn_back").frame(width: 34, height: 34)
                }
                .buttonStyle(Squish())
                Outlined(text: L10n.t("album.set\(set)"), size: 17)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .padding(.horizontal, 30).frame(height: 40)
                    .background(FillSprite("album_banner"))   // Igor's scroll (Dec 22)
                Spacer(minLength: 0)
            }
            .environment(\.layoutDirection, .leftToRight)
            if s.jokers > 0 {
                HStack(spacing: 4) {
                    Sprite("card_joker").frame(width: 18, height: 25)
                    Text(L10n.t("album.joker") + "  ×\(s.jokers)").font(Theme.font(PopupHost.compact ? 11 : 12)).foregroundColor(Theme.ink)
                        .lineLimit(2).minimumScaleFactor(0.8)
                }
            }
            VStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { col in
                            let c = row * 3 + col
                            let id = Album.cardId(set: set, card: c)
                            let n = store.game.cardCount(id)
                            CardView(set: set, card: c, owned: n, size: cw)
                                .frame(width: cw * 0.72, height: cw)
                                .onTapGesture {
                                    if n == 0, s.jokers > 0, store.useJoker(id) { Sound.play(.sparkle) }
                                }
                        }
                    }
                }
            }
            .padding(.bottom, 4)
            .environment(\.layoutDirection, .leftToRight)
            // round 12: the set also pays a chest and a pack, the bar showed only energy and gems and looked stingy
            VStack(spacing: 4) {
                Text(L10n.t(full ? "album.done" : "album.reward")).font(Theme.font(13)).foregroundColor(Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                HStack(spacing: 5) {
                    ForEach(Array(setRewards(set).enumerated()), id: \.offset) { _, x in
                        RewardTile(reward: x, size: PopupHost.compact ? 36 : 42, look: full ? .done : .plain, countOne: true)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
            }
            .fixedSize()
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Stretch("panel_paper", corner: 0.3))
            .opacity(full ? 0.6 : 1)
        }
    }
}

/// Honest pack odds (App Store 3.1.1): size, guaranteed card, golden chance and pity.
/// Shown in the album and next to every paid random pack (joker offer, album offer, shop bundle).
struct PackOddsList: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Outlined(text: L10n.t("album.odds.t"), size: 15)
            ForEach(Array(PackKind.allCases.enumerated()), id: \.offset) { i, k in
                HStack(spacing: 8) {
                    Sprite("pack_\(i)").frame(width: 40, height: 30)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(L10n.t("album.odds.cards", k.size)).font(Theme.font(12)).foregroundColor(Theme.ink)
                        if let m = k.guaranteedStars {
                            Text(L10n.t("album.odds.min", m)).font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.8))
                        }
                        if let p = Album.goldPity(k) {
                            Text(L10n.t("album.odds.gold", Int((k.goldChance * 100).rounded()), p)).font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.8))
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
            Text(L10n.t("album.odds.new", Album.pity)).font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .background(Stretch("panel_paper", corner: 0.2))
    }
}
