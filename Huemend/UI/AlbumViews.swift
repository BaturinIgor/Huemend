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

    var body: some View {
        let s = store.state
        let inner = width - 48
        let done = (0..<Album.sets).filter { store.game.setProgress($0) == Album.cardsPerSet }.count
        PopupCard(title: L10n.t("album.title"), width: width, close: { store.overlay = nil }) {
            VStack(spacing: 8) {
                if let k = openedKind {
                    packReveal(kind: k, inner: inner)
                } else if let set = openSet {
                    setPage(set, inner: inner)
                } else {
                    HStack(spacing: 6) {
                        Outlined(text: L10n.t("album.sets", done), size: 15)
                        Spacer(minLength: 0)
                        Text(L10n.t("album.days", Album.month(Date()).daysLeft + 1))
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

    /// Honest pack odds (App Store 3.1.1): size, guaranteed card, golden chance and pity.
    private var oddsList: some View {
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
        let any = PackKind.allCases.contains { (s.packs[$0.rawValue] ?? 0) > 0 }
        return VStack(spacing: 2) {
            HStack(spacing: 6) {
                ForEach(Array(PackKind.allCases.enumerated()), id: \.offset) { i, k in
                    let n = s.packs[k.rawValue] ?? 0
                    Button { open(k) } label: {
                        VStack(spacing: 0) {
                            Sprite("pack_\(i)").frame(width: (inner - 24) / 4, height: (inner - 24) / 4 * 0.75)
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

    private func packReveal(kind: PackKind, inner: CGFloat) -> some View {
        let i = PackKind.allCases.firstIndex(of: kind) ?? 0
        let cw = min(110, (inner - 18) / 3)
        return VStack(spacing: 8) {
            Sprite(flipped == 0 ? "pack_\(i)_open1" : "pack_\(i)_open2").frame(width: 120, height: 92)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(cw * 0.72), spacing: 8), count: 3), spacing: 8) {
                ForEach(Array(opened.enumerated()), id: \.offset) { n, d in
                    let p = AlbumUI.parse(d.id)
                    ZStack {
                        if n < flipped {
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
                withAnimation(.easeInOut(duration: 0.2)) { openedKind = nil }
            }
        }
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
            HStack(spacing: 8) {
                Text(L10n.t(full ? "album.done" : "album.reward")).font(Theme.font(13)).foregroundColor(Theme.ink)
                    .lineLimit(1)
                Sprite("ic_energy").frame(width: 20, height: 20)
                Outlined(text: "\(r.energy)", size: 13)
                Sprite("ic_gem").frame(width: 20, height: 20)
                Outlined(text: "\(r.gems)", size: 13)
                if let p = r.pack { Sprite("pack_\(PackKind.allCases.firstIndex(of: p) ?? 0)").frame(width: 28, height: 22) }
            }
            .environment(\.layoutDirection, .leftToRight)
            .fixedSize()
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Stretch("panel_paper", corner: 0.3))
            .opacity(full ? 0.6 : 1)
        }
    }
}
