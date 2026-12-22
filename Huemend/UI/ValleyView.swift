//
//  ValleyView.swift
//  The current location: grey picture turns into colour as objects are restored (paint wave),
//  eight objects to repair for stars, Plum tells the chapter.
//

import SwiftUI
import HueCore

struct ValleyView: View {
    @ObservedObject var store: GameStore
    let size: CGSize
    @State private var wave: CGFloat = 1
    @State private var shownProgress: Double = 0
    @State private var before: Double = 0

    var body: some View {
        let goldLoc = store.game.nextGolden.flatMap { t in store.game.catalog.locations.first { $0.id == t.location } }
        let loc = store.heldLocation.flatMap { id in store.game.catalog.locations.first { $0.id == id } }
            ?? goldLoc ?? store.game.currentLocation ?? store.game.catalog.locations.last!
        let gold = store.game.goldProgress(loc.id)
        let progress = store.game.colorProgress(loc.id)
        ZStack {
            SceneBackground(name: "loc_\(loc.id)_grey")
            // colour already earned stays; only the new share sweeps in with the wave
            SceneBackground(name: "loc_\(loc.id)")
                .opacity(0.15 + 0.85 * before)
            SceneBackground(name: "loc_\(loc.id)")
                .opacity(max(0, shownProgress - before) * 0.85 / max(0.01, 1 - (0.15 + 0.85 * before)))
                .mask(
                    Circle()
                        .frame(width: size.height * 2.4 * wave, height: size.height * 2.4 * wave)
                        .position(x: size.width / 2, y: size.height * 0.62)
                )
            // Golden Valley: the evening-light painting of the place comes in with every gilded object
            // (Igor's art loc_<id>_gold; until it arrives a warm glow from the existing halo effect)
            if gold > 0 {
                if Art.ui("loc_\(loc.id)_gold") != nil {
                    SceneBackground(name: "loc_\(loc.id)_gold").opacity(gold)
                        .animation(.easeInOut(duration: 1.2), value: gold)
                } else {
                    HaloGlow(size: size.width * 1.6)
                        .opacity(0.55 * gold)
                        .position(x: size.width * 0.5, y: size.height * 0.18)
                        .frame(width: size.width, height: size.height)
                        .clipped()
                        .animation(.easeInOut(duration: 1.2), value: gold)
                }
            }
            DecorLayer(store: store, loc: loc.id, size: size)
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if !store.goldenBurst.isEmpty {
                    RewardBurst(items: RewardBurst.items(store.goldenBurst), tile: 54, delay: 0.1)
                        .padding(.bottom, 10)
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                        .allowsHitTesting(false)
                }
                ObjectsPanel(store: store, loc: loc, width: min(size.width - 24, 560))
                    .padding(.bottom, 8)
            }
        }
        .frame(width: size.width, height: size.height)
        // r11 art QA: the paint-wave mask is wider than the screen and pushed the whole screen to the right
        .clipped()
        .onAppear { shownProgress = progress; before = progress }
        .onChange(of: store.waveLocation) { w in
            guard w != nil else { return }
            before = shownProgress
            wave = 0.02
            shownProgress = progress
            withAnimation(.easeOut(duration: 1.4)) { wave = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                before = shownProgress
                store.waveLocation = nil
            }
        }
        .onChange(of: store.state.locationIndex) { _ in
            shownProgress = store.game.colorProgress(store.heldLocation ?? store.game.currentLocation?.id ?? "")
            before = shownProgress
        }
        .onChange(of: store.heldLocation) { _ in
            shownProgress = store.game.colorProgress(store.heldLocation ?? store.game.currentLocation?.id ?? "")
            before = shownProgress
        }
    }
}

struct ObjectsPanel: View {
    @ObservedObject var store: GameStore
    let loc: LocationDef
    let width: CGFloat
    @State private var decor = false

    var body: some View {
        let colsN = 4
        let w = (width - 24 - CGFloat(colsN - 1) * 6) / CGFloat(colsN)
        let li = store.game.catalog.locations.firstIndex { $0.id == loc.id } ?? 0
        let golden = store.game.goldenOpen || store.game.goldenFinished
        VStack(spacing: 6) {
            if golden {
                HStack(spacing: 6) {
                    Sprite("ic_star").frame(width: 18, height: 18)
                    Outlined(text: L10n.t("golden.title"), size: 15, color: Theme.gold)
                    Spacer()
                    if let t = store.game.nextGolden {
                        HStack(spacing: 2) {
                            ForEach(Array(t.rewards.enumerated()), id: \.offset) { _, r in
                                Sprite(OrderCard.icon(r)).frame(width: 18, height: 18)
                                // r12: bare icons did not say what gilding pays
                                if let n = OrderCard.amount(r) { Outlined(text: "+\(n)", size: 12) }
                            }
                            if t.lastInLocation { Sprite(OrderCard.icon(.pack(.gold))).frame(width: 18, height: 18) }
                        }
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(Color.black.opacity(0.25)))
                    }
                    Outlined(text: L10n.t("golden.progress", store.game.goldenCount, store.game.goldenTotal), size: 13)
                }
            }
            HStack {
                Outlined(text: L10n.t("loc.\(loc.id)"), size: 20)
                Spacer()
                // coin sink (Igor Dec 21): decorations for a reached location
                if li <= store.state.locationIndex {
                    Button { withAnimation(.easeInOut(duration: 0.2)) { decor.toggle() } } label: {
                        HStack(spacing: 3) {
                            Sprite(decor ? "ic_star" : "decor_\(loc.id)_0").frame(width: 20, height: 20)
                            Outlined(text: L10n.t(decor ? "valley.repair" : "valley.decor"), size: 13)
                        }
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Stretch(decor ? "btn_blue" : "btn_yellow"))
                    }
                    .buttonStyle(Squish())
                }
                HStack(spacing: 4) {
                    Sprite("ic_star").frame(width: 22, height: 22)
                    Outlined(text: L10n.num(store.state.stars), size: 20)
                }
                .hudAnchor("stars")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(w), spacing: 6), count: colsN), spacing: 6) {
                if decor {
                    ForEach(0..<Market.decorKinds.count, id: \.self) { k in
                        DecorCard(store: store, locIndex: li, loc: loc.id, kind: k, width: w)
                    }
                } else {
                    ForEach(Array(loc.objects.enumerated()), id: \.offset) { i, obj in
                        ObjectCard(store: store, loc: loc.id, index: i, obj: obj, width: w)
                    }
                }
            }
        }
        .padding(12)
        .background(Stretch("panel_dark", corner: 0.25).opacity(0.92))
        .frame(width: width)
    }
}

struct ObjectCard: View {
    @ObservedObject var store: GameStore
    let loc: String
    let index: Int
    let obj: ObjectDef
    let width: CGFloat
    @State private var pop: CGFloat = 1

    var body: some View {
        let done = store.game.isRestored(location: loc, object: obj.id)
        let gold = store.game.nextGolden
        let goldNext = gold.map { $0.location == loc && $0.object == obj.id } ?? false
        let gilded = store.game.isGilded(location: loc, object: obj.id)
        let can = goldNext ? store.game.canGild : store.state.stars >= obj.stars
        let isNext = goldNext || store.game.nextObject?.id == obj.id
        VStack(spacing: 2) {
            Sprite("obj_\(loc)_\(index)_\(done ? "fixed" : "broken")")
                .frame(width: width * 0.86, height: width * 0.7)
                .background { if gilded { HaloGlow(size: width * 0.95) } }
                .overlay { if gilded { Twinkles(size: width * 0.8, count: 3) } }
                .scaleEffect(pop)
            if goldNext, let g = gold {
                Button {
                    store.gild()
                    if store.game.isGilded(location: loc, object: obj.id) {
                        var t = Transaction(); t.disablesAnimations = true
                        withTransaction(t) { pop = 1.3 }
                        DispatchQueue.main.async { withAnimation(.spring(response: 0.4, dampingFraction: 0.4)) { pop = 1 } }
                    }
                } label: {
                    VStack(spacing: 0) {
                        HStack(spacing: 2) {
                            Sprite("ic_star").frame(width: 13, height: 13)
                            Outlined(text: L10n.num(g.stars), size: 13)
                        }
                        HStack(spacing: 2) {
                            Sprite("ic_coin").frame(width: 13, height: 13)
                            Outlined(text: L10n.num(g.coins, shortFrom: 1000), size: 13)
                        }
                    }
                    .frame(width: width * 0.86)
                    .padding(.vertical, 3)
                    .background(Stretch(can ? "btn_yellow" : "btn_grey"))
                }
                .buttonStyle(Squish())
            } else if done {
                Sprite("order_check").frame(width: 22, height: 22)
            } else {
                Button {
                    store.restore(obj.id)
                    if store.game.isRestored(location: loc, object: obj.id) {
                        var t = Transaction(); t.disablesAnimations = true
                        withTransaction(t) { pop = 1.3 }
                        DispatchQueue.main.async { withAnimation(.spring(response: 0.4, dampingFraction: 0.4)) { pop = 1 } }
                    }
                } label: {
                    HStack(spacing: 2) {
                        Sprite("ic_star").frame(width: 15, height: 15)
                        Outlined(text: "\(obj.stars)", size: 14)
                    }
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Stretch(can ? "btn_green" : "btn_grey"))
                }
                .buttonStyle(Squish())
            }
        }
        .frame(width: width)
        .padding(.vertical, 4)
        .background(Stretch("tile_glow", corner: 0.3).opacity(isNext && can ? 0.8 : 0))
    }
}

/// One decoration for coins: bought once, then it stands in the scene above the panel.
struct DecorCard: View {
    @ObservedObject var store: GameStore
    let locIndex: Int
    let loc: String
    let kind: Int
    let width: CGFloat

    var body: some View {
        let owned = (store.state.decor["\(loc)/\(Market.decorKinds[kind])"] ?? 0) > 0
        let price = Market.decorPrice(location: locIndex, kind: kind)
        VStack(spacing: 2) {
            Sprite("decor_\(loc)_\(kind)")
                .frame(width: width * 0.8, height: width * 0.7)
            if owned {
                Sprite("order_check").frame(width: 22, height: 22)
            } else {
                Button { store.buyDecor(location: locIndex, kind: kind) } label: {
                    HStack(spacing: 2) {
                        Sprite("ic_coin").frame(width: 15, height: 15)
                        Outlined(text: L10n.num(price, shortFrom: 10_000), size: 13)
                    }
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Stretch(store.state.coins >= price ? "btn_green" : "btn_grey"))
                }
                .buttonStyle(Squish())
            }
        }
        .frame(width: width)
        .padding(.vertical, 4)
    }
}

/// Bought decorations stand along the path in the scene: fixed spots, back row smaller.
struct DecorLayer: View {
    @ObservedObject var store: GameStore
    let loc: String
    let size: CGSize
    private static let spots: [(x: CGFloat, y: CGFloat, s: CGFloat)] = [
        (0.10, 0.50, 1), (0.90, 0.50, 1), (0.28, 0.46, 0.85), (0.72, 0.46, 0.85),
        (0.18, 0.40, 0.7), (0.82, 0.40, 0.7), (0.40, 0.38, 0.65), (0.60, 0.38, 0.65)
    ]

    var body: some View {
        let base = min(size.width, size.height) * 0.16
        ZStack {
            ForEach(0..<Market.decorKinds.count, id: \.self) { k in
                if (store.state.decor["\(loc)/\(Market.decorKinds[k])"] ?? 0) > 0 {
                    let p = Self.spots[k % Self.spots.count]
                    Sprite("decor_\(loc)_\(k)")
                        .frame(width: base * p.s, height: base * p.s)
                        .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
                        .position(x: size.width * p.x, y: size.height * p.y)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
