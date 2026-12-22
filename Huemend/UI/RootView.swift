//
//  RootView.swift
//  Board screen (HUD, orders, board, bottom bar) and the Valley screen, flights between them,
//  Plum's helper bubble and popups. Everything is sized from the window: no scroll, nothing wider.
//

import SwiftUI
import HueCore

struct RootView: View {
    /// Screenshot tests have no real safe area: they set the device's insets here.
    static var forcedInsets: (top: CGFloat, bottom: CGFloat)?
    @ObservedObject var store: GameStore
    @State private var frames: [String: CGRect] = [:]
    @State private var selected: Int?
    /// The intro comic plays once, before the very first lesson (never in screenshot tests).
    @State private var showIntro = RootView.forcedInsets == nil && !UserDefaults.standard.bool(forKey: "introSeen")
        && !GameStore.shared.tutorial.isDone && GameStore.shared.tutorial.step == .intro

    var body: some View {
        GeometryReader { geo in
            let W = geo.size.width, H = geo.size.height
            // r11: iPad cards a notch bigger (they looked phone-sized in the middle of a big screen)
            let popScale: CGFloat = W >= 700 ? min(1.35, (H - 120) / 820) : 1
            let _ = { PopupHost.screenH = H; PopupHost.scale = popScale }()
            let safeTop = Self.forcedInsets?.top ?? geo.safeAreaInsets.top
            let safeBottom = Self.forcedInsets?.bottom ?? geo.safeAreaInsets.bottom
            // villagers stand above the board (genre layout); the board takes the rest, edge to edge
            // r7 (Igor): fixed-size cards with the villager on the left: a low strip, a bigger board
            // Igor (Dec 21): the buttons row moved into a 2×3 block left of the orders, the strip got taller
            // r11: on an iPad the counters and the villagers are drawn 1.2–1.25 times bigger (they were
            // phone-sized on a big screen); the board gives up about 4 % of a cell for it
            let wide = W > 700
            let hudScale: CGFloat = wide ? 1.2 : 1
            let stripScale: CGFloat = wide ? 1.25 : 1
            let hudH: CGFloat = floor(56 * hudScale)
            let orderH: CGFloat = wide ? 240 : (H < 700 ? 138 : 166)
            let toolH: CGFloat = 0
            // r8: the slot under the board only reserves what the home-indicator area can't hold;
            // the chain row / tips may hang into the safe area, the board gets the rest
            let infoH: CGFloat = max(30, 62 - safeBottom)
            // Igor's carved board frame (Dec 21) takes 12 pt a side
            let avail = H - safeTop - max(safeBottom, 6) - hudH - toolH - orderH - infoH - 14 - 16
            let cell = floor(min((W - 26) / 7, avail / 9, 92))
            // iPad: bars stay a phone-like column around the board instead of stretching edge to edge
            let UW = min(W, 7 * cell + 60)
            let loc = store.game.currentLocation?.id ?? "square"
            ZStack {
                // the board's backdrop is grey and fills with colour as the location is restored
                // always under everything: no bare edge behind the valley either
                SceneBackground(name: "loc_\(loc)_grey")
                SceneBackground(name: "loc_\(loc)")
                    // the first screen must already look bright (Igor, Dec 20): colour starts at 65 %
                    .opacity(store.screen == .board ? 0.65 + 0.35 * store.game.colorProgress(loc) : 0)
                if store.screen == .board {
                    VStack(spacing: 4) {
                        TopBar(store: store, width: UW / hudScale)
                            .frame(height: 56)
                            .scaleEffect(hudScale)
                            .frame(width: UW, height: hudH)
                        // Igor (Dec 21): no bottom bar, the board is the main thing. Valley, events and the
                        // basket sit right under the counters; Plum's tips and villager lines take this row
                        // for a few seconds, a selected item shows its info here.
                        Spacer(minLength: 0)
                        // the villagers stand right on the board's top edge, like Merge Restyle
                        // r11: on a wide screen the strip starts at the board's column and runs to the screen
                        // edge (it used to be cut at the column: a villager sliced in half, a visible seam)
                        OrderStrip(store: store, width: UW + (W - UW) / 2, height: orderH, scale: stripScale)
                            .frame(width: UW, height: orderH, alignment: .leading)
                            .zIndex(5)
                            .padding(.bottom, -6)
                        BoardView(store: store, cell: cell, selected: $selected)
                            .padding(4)
                            .background(Stretch("panel_dark", corner: 0.2).opacity(0.8))
                            .padding(8)
                            .background(Stretch("board_frame", corner: 0.14))
                            .shadow(color: .black.opacity(0.3), radius: 6, y: 3)
                            .overlay { if store.game.isFrenzy { FrenzyFrame(beat: store.idleBeat, size: cell * 2.2).transition(.opacity) } }
                            .animation(.easeInOut(duration: 0.3), value: store.game.isFrenzy)
                            .hudAnchor("board")
                        // genre: a tapped item shows its whole chain under the board; otherwise the combo meter
                        // r8 (Igor): Plum's tips and villager lines live under the board, never over the
                        // rewards or the buttons; a tapped item's chain wins over them
                        Group {
                            if (selected.map { store.state.cells[$0] != nil } ?? false) || store.lastSold != nil {
                                SelectionInfo(store: store, selected: $selected)
                            } else if let line = store.orderLine {
                                OrderLineView(store: store, line: line, width: UW, orderH: orderH)
                                    .transition(.opacity)
                            } else if store.plumLine != nil {
                                PlumHelper(store: store, width: UW, compact: true, strip: true)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .allowsHitTesting(store.tutorial.isDone || !store.tutorial.step.isBlocking)
                            } else {
                                ComboBar(store: store, clock: store.clock, width: UW)
                            }
                        }
                        .animation(.easeInOut(duration: 0.2), value: store.orderLine)
                        .frame(width: UW, height: infoH, alignment: .top)
                        .zIndex(6)
                        Spacer(minLength: 0)
                    }
                    .frame(width: UW)
                    .padding(.top, safeTop)
                    .padding(.bottom, max(safeBottom, 6))
                    .transition(.opacity)
                } else {
                    ValleyView(store: store, size: geo.size)
                        .transition(.opacity)
                    VStack {
                        TopBar(store: store, width: min(W, 700) / hudScale)
                            .frame(width: min(W, 700) / hudScale, height: 56)
                            .scaleEffect(hudScale).frame(width: min(W, 700), height: hudH).padding(.top, safeTop)
                        Spacer()
                    }
                    ValleyNav(store: store, safeTop: safeTop + hudH - 56)
                }
                if store.screen == .valley {
                    PlumHelper(store: store, width: W)
                        .padding(.top, safeTop + 118)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                FlightsLayer(store: store, frames: frames, cell: cell)
                    .allowsHitTesting(false)
                if store.overlay == .studio {
                    // the paint studio is its own full screen (zoom + pan), not a card
                    StudioScreen(store: store, size: geo.size, safeTop: safeTop, safeBottom: safeBottom)
                        .transition(.opacity)
                        .zIndex(50)
                } else if store.overlay == .workshops {
                    WorkshopsScreen(store: store, clock: store.clock, size: geo.size, safeTop: safeTop, safeBottom: safeBottom)
                        .transition(.opacity)
                        .zIndex(50)
                } else if let o = store.overlay {
                    Theme.dim.ignoresSafeArea().onTapGesture { if case .levelUp = o { } else { store.overlay = nil } }
                    PopupHost(store: store, overlay: o, width: min(W - 32, 420), selected: $selected)
                        // iPad: the same tuned layout, just larger
                        .scaleEffect(popScale)
                        // r12: cards sit in the space under the HUD, a tall one no longer covers the counters
                        .padding(.top, hudH)
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                        .zIndex(50)
                }
                if showIntro {
                    IntroComic(shown: $showIntro)
                        .transition(.opacity)
                        .zIndex(100)
                }
                if let t = store.toast {
                    HStack(spacing: 10) {
                        // a villager's thanks comes with their happy face
                        if t.hasPrefix("order."), let v = t.split(separator: ".").dropFirst().first {
                            Portrait(villager: String(v), mood: "joy").frame(width: 46, height: 46)
                        }
                        Text(L10n.t(t))
                            .font(Theme.font(15)).foregroundColor(Theme.ink)
                            .multilineTextAlignment(.center)
                    }
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .frame(maxWidth: min(W - 48, 380))
                        .background(Stretch("panel_paper"))
                        .shadow(radius: 6)
                        .padding(.top, safeTop + 64)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(60)
                        .allowsHitTesting(false)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.toast)
            .coordinateSpace(name: "root")
            .onPreferenceChange(HUDFramesKey.self) { frames = $0 }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.overlay)
            .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
        }
    }
}

/// Valley screen: back to the board (top left under the HUD).
struct ValleyNav: View {
    @ObservedObject var store: GameStore
    let safeTop: CGFloat
    var body: some View {
        VStack {
            HStack {
                Button {
                    Sound.play(.click)
                    withAnimation(.easeInOut(duration: 0.35)) { store.screen = .board }
                } label: {
                    HStack(spacing: 6) {
                        Sprite("gen_paint_0").frame(width: 30, height: 30)
                        Outlined(text: L10n.t("btn.board"), size: 17)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Stretch("btn_orange"))
                }
                .buttonStyle(Squish())
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, safeTop + 62)
            Spacer()
        }
    }
}

struct BottomBar: View {
    @ObservedObject var store: GameStore
    @Binding var selected: Int?
    let width: CGFloat
    @State private var showTray = false

    var body: some View {
        let loc = store.game.currentLocation?.id ?? "square"
        let canRestore = (store.game.nextObject?.stars ?? Int.max) <= store.state.stars
        HStack(spacing: 4) {
            // every button in this row has one look (Igor, Dec 21)
            FeatureIcon(store: store, icon: "obj_\(loc)_0_fixed", label: L10n.num(store.state.stars), dot: canRestore,
                        a11y: "loc.\(loc)") {
                withAnimation(.easeInOut(duration: 0.35)) { store.screen = .valley }
            }
            .hudAnchor("stars_btn")
            Spacer(minLength: 0)
            EventDock(store: store, showTray: $showTray)
            Spacer(minLength: 0)
            FeatureIcon(store: store, icon: "storage_basket", label: "\(store.state.storage.count)/\(store.state.storageSize)",
                        a11y: "storage.title") { store.present(.storage) }
        }
        .padding(.horizontal, 10)
        // "More": every other feature on a tray right under this row, over the orders
        .overlay(alignment: .top) {
            if showTray {
                FeatureTray(store: store, width: width - 20) { showTray = false }
                    .fixedSize()
                    .offset(y: 58)
                    .transition(.scale(scale: 0.8, anchor: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: showTray)
    }
}

/// What is selected on the board: name, level and actions (sell, to storage).
/// «Мастерская» of a generator's chain: level stars + coin price of the next level.
struct GenUpgradeButton: View {
    @ObservedObject var store: GameStore
    let chain: String

    var body: some View {
        let lvl = store.game.genLevel(chain)
        HStack(spacing: 3) {
            HStack(spacing: 0) {
                ForEach(0..<Market.genMaxLevel, id: \.self) { i in
                    Image(systemName: i < lvl ? "star.fill" : "star")
                        .font(.system(size: 8, weight: .black))
                        .foregroundColor(i < lvl ? Color(red: 1, green: 0.78, blue: 0.2) : Theme.ink.opacity(0.35))
                }
            }
            if let price = store.game.genUpgradePrice(chain) {
                Button { store.upgradeGenerator(chain) } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "arrow.up").font(.system(size: 10, weight: .black)).foregroundColor(.white)
                        Sprite("ic_coin").frame(width: 14, height: 14)
                        Outlined(text: L10n.num(price, shortFrom: 10_000), size: 12)
                    }
                    .padding(.horizontal, 7).padding(.vertical, 4)
                    .background(Stretch(store.state.coins >= price ? "btn_green" : "btn_grey"))
                }
                .buttonStyle(Squish())
                .accessibilityLabel(L10n.t("gen.upgrade"))
            }
        }
    }
}

struct SelectionInfo: View {
    @ObservedObject var store: GameStore
    @Binding var selected: Int?

    var body: some View {
        Group {
            if let c = selected, let p = store.state.cells[c] {
                VStack(spacing: 3) {
                    HStack(spacing: 6) {
                    Text(title(p)).font(Theme.font(13)).foregroundColor(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if case .item(let it) = p {
                            Button { store.sell(c); selected = nil } label: {
                                HStack(spacing: 2) {
                                    Sprite("ic_coin").frame(width: 14, height: 14)
                                    Outlined(text: "+\(it.value)", size: 12)
                                }
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Stretch("btn_yellow"))
                            }
                            .buttonStyle(Squish())
                        }
                        if case .generator(let g) = p, g.chain != Winter.chain {
                            GenUpgradeButton(store: store, chain: g.chain)
                        }
                        if p.isMovable {
                            Button { store.store(c); selected = nil } label: {
                                Outlined(text: L10n.t("btn.store"), size: 12)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Stretch("btn_blue"))
                            }
                            .buttonStyle(Squish())
                        }
                    }
                    if let it = chainItem(p) { ChainRow(store: store, item: it) }
                }
                .padding(.horizontal, 8).padding(.vertical, 4)
                .frame(maxWidth: .infinity)
                .background(Stretch("panel_paper", corner: 0.25))
            } else if let sold = store.lastSold {
                Button { store.undoSell() } label: {
                    HStack(spacing: 6) {
                        Sprite(Art.itemName(sold.item)).frame(width: 30, height: 30)
                        Outlined(text: L10n.t("btn.undo"), size: 14)
                        Sprite("ic_coin").frame(width: 14, height: 14)
                        Outlined(text: "-\(sold.item.value)", size: 12)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Stretch("btn_orange"))
                }
                .buttonStyle(Squish())
                .frame(maxWidth: .infinity)
                .transition(.scale.combined(with: .opacity))
            } else if store.plumLine != nil {
                Spacer(minLength: 0)
            } else {
                Text(L10n.t("hint.select")).font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.75))
                    .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.6)
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .background(Stretch("panel_paper", corner: 0.25).opacity(0.85))
            }
        }
        .frame(height: 62)
    }

    private func chainItem(_ p: Piece) -> Item? {
        switch p {
        case .item(let it), .bubble(let it, _): return it
        case .generator(let g): return Item(g.chain, 0)
        default: return nil
        }
    }

    private func title(_ p: Piece) -> String {
        switch p {
        case .item(let it): return L10n.t("chain.\(it.chain)") + " · " + L10n.t("lvl", it.tier + 1)
        case .generator(let g): return L10n.t("gen.name") + " · " + L10n.t("lvl", g.tier + 1)
        case .gift: return L10n.t("piece.gift")
        case .chest: return L10n.t("piece.chest")
        case .rainbow: return L10n.t("piece.rainbow")
        case .visitor: return L10n.t("piece.visitor")
        case .pinata: return L10n.t("piece.pinata")
        case .fog: return L10n.t("piece.fog")
        case .bubble(let it, _): return L10n.t("chain.\(it.chain)") + " · " + L10n.t("lvl", it.tier + 1)
        }
    }
}

/// Plum with a speech bubble: tutorial steps, feature intros, "almost there" nudges. Tap closes soft lines.
struct PlumHelper: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    /// Inside the bottom bar (board screen): never covers the board.
    var compact = false
    /// Full-width row above the board: small Plum, two lines of text.
    var strip = false
    @State private var bob: CGFloat = 0

    var body: some View {
        if let key = store.plumLine {
            let tight = compact && PopupHost.compact && !strip
            HStack(alignment: compact ? .center : .bottom, spacing: compact ? 0 : -6) {
                if !tight {
                Sprite(store.tutorial.isDone ? (store.state.equippedSkin.map { "plum_skin_\($0)" } ?? "plum_happy") : "plum_pointing")
                    .frame(width: strip ? 46 : compact ? 58 : 78, height: strip ? 46 : compact ? 58 : 78)
                    .offset(y: bob)
                    .padding(.top, strip ? 0 : compact ? -14 : 0)
                }
                Text(L10n.t(key))
                    .font(Theme.font(tight ? 12 : compact ? 13 : 14))
                    .foregroundColor(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .lineLimit(strip ? 2 : compact ? 4 : nil)
                    .minimumScaleFactor(compact ? 0.75 : 0.7)
                    .fixedSize(horizontal: false, vertical: !compact)
                    .padding(.horizontal, tight ? 8 : compact ? 12 : 10).padding(.vertical, compact ? 6 : 10)
                    .frame(maxWidth: compact ? .infinity : min(width - 110, 320), maxHeight: compact && !strip ? .infinity : nil, alignment: .leading)
                    .background(Stretch(compact ? "panel_paper" : "panel_tooltip", corner: compact ? 0.25 : 0.3))
                    .padding(.bottom, compact ? 0 : 26)
            }
            .padding(.leading, compact ? 0 : 8)
            .padding(.horizontal, strip ? 8 : 0)
            .id(key)
            .transition(.move(edge: .leading).combined(with: .opacity))
            .onTapGesture {
                Sound.play(.click, volume: 0.5)
                if store.tutorial.step.isBlocking { return }
                withAnimation(.spring()) {
                    if !store.tutorial.isDone && store.tutorialLine == key { store.finishTutorialStepIfSoft() }
                    else { store.plumLine = store.tutorialLine }
                }
            }
            .onAppear {
                // r5: after the tutorial a tip over the board leaves on its own, so the orders stay clear
                if strip, store.tutorial.isDone {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        if store.plumLine == key, store.tutorial.isDone { withAnimation(.easeOut(duration: 0.3)) { store.plumLine = nil } }
                    }
                }
                withAnimation(.easeInOut(duration: 0.5).repeatCount(3, autoreverses: true)) { bob = -6 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { withAnimation(.spring()) { bob = 0 } }
                if store.tutorial.isDone || !store.tutorial.step.isBlocking {
                    // feature / nudge lines leave by themselves
                    DispatchQueue.main.asyncAfter(deadline: .now() + 7) {
                        if store.plumLine == key, store.tutorialLine != key { withAnimation { store.plumLine = store.tutorialLine } }
                    }
                }
            }
        }
    }
}

/// Items flying from a generator to their cell, rewards flying to the HUD counters.
struct FlightsLayer: View {
    @ObservedObject var store: GameStore
    let frames: [String: CGRect]
    let cell: CGFloat

    var body: some View {
        ZStack {
            ForEach(store.flights) { f in
                FlightView(flight: f, from: point(f.from), to: target(f.to), size: cell) { store.landed(f) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func point(_ c: Int) -> CGPoint {
        guard let b = frames["board"] else { return CGPoint(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY) }
        let cols = store.game.balance.cols
        return CGPoint(x: b.minX + 6 + (CGFloat(c % cols) + 0.5) * cell, y: b.minY + 6 + (CGFloat(c / cols) + 0.5) * cell)
    }

    private func target(_ t: Flight.Target) -> CGPoint {
        switch t {
        case .cell(let c): return point(c)
        case .hud(let k):
            let key = (k == "stars" && frames["stars"] == nil) ? "stars_btn" : k
            if let r = frames[key] { return CGPoint(x: r.minX + 18, y: r.midY) }
            return .zero
        }
    }
}

struct FlightView: View {
    let flight: Flight
    let from: CGPoint
    let to: CGPoint
    let size: CGFloat
    let landed: () -> Void

    var body: some View {
        let isCell: Bool = { if case .cell = flight.to { return true }; return false }()
        let dur = isCell ? 0.28 : 0.65
        ZStack {
            ForEach(0..<flight.count, id: \.self) { k in
                FlightCopy(sprite: flight.sprite, from: from, to: to,
                           side: isCell ? 0 : CGFloat(k - flight.count / 2) * 14,
                           arc: isCell ? -size * 0.7 : -90 - CGFloat(k) * 12,
                           size: isCell ? size * 0.86 : 30, grow: isCell,
                           duration: dur, delay: Double(k) * 0.07)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + dur + Double(max(0, flight.count - 1)) * 0.07 + 0.02) { landed() }
        }
    }
}

struct FlightCopy: View {
    let sprite: String
    let from: CGPoint
    let to: CGPoint
    let side: CGFloat
    let arc: CGFloat
    let size: CGFloat
    let grow: Bool
    let duration: Double
    let delay: Double
    @State private var t: CGFloat = 0

    var body: some View {
        Sprite(sprite)
            .frame(width: size, height: size)
            .modifier(ArcMove(t: t, from: from, to: to, side: side, arc: arc, grow: grow))
            .onAppear { withAnimation(.easeIn(duration: duration).delay(delay)) { t = 1 } }
    }
}

/// Position along a parabola: animatable, so the arc is really followed (not a straight line).
struct ArcMove: AnimatableModifier {
    var t: CGFloat
    let from: CGPoint
    let to: CGPoint
    let side: CGFloat
    let arc: CGFloat
    let grow: Bool
    var animatableData: CGFloat {
        get { t }
        set { t = newValue }
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(grow ? 0.6 + 0.4 * t : 1.15 - 0.35 * t)
            .opacity(!grow && t > 0.97 ? 0 : 1)
            .position(x: from.x + (to.x - from.x) * t + side * sin(.pi * t),
                      y: from.y + (to.y - from.y) * t + arc * 4 * t * (1 - t))
    }
}

/// Rainbow Frenzy: four painted rainbow corners hug the board and breathe on the idle beat
/// (replaces a full-board shadow that tinted every tile and cost an off-screen pass per frame).
struct FrenzyFrame: View {
    let beat: Int
    let size: CGFloat

    var body: some View {
        let pulse: CGFloat = beat % 2 == 0 ? 1.06 : 0.97
        ZStack {
            corner.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            corner.scaleEffect(x: -1, y: 1).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            corner.scaleEffect(x: 1, y: -1).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            corner.scaleEffect(x: -1, y: -1).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .padding(-size * 0.18)
        .scaleEffect(pulse)
        .animation(.easeInOut(duration: 0.8), value: beat)
        .allowsHitTesting(false)
        .environment(\.layoutDirection, .leftToRight)
    }

    private var corner: some View {
        Sprite("frenzy_corner").frame(width: size, height: size)
    }
}

/// A villager's line about its order (and every reward, when the card shows "+N").
struct OrderLineView: View {
    @ObservedObject var store: GameStore
    let line: GameStore.OrderLine
    let width: CGFloat
    let orderH: CGFloat

    var body: some View {
        let UW = width
        HStack(spacing: 6) {
                                    if let o = store.state.orders.first(where: { $0.id == line.order }) {
                                        Sprite("vil_\(o.villager)_master").frame(width: 40, height: 44)   // whole figure, never clipped
                                    }
                                    Text(L10n.t(line.key))
                                        .font(Theme.font(13)).foregroundColor(Theme.ink)
                                        .lineLimit(2).minimumScaleFactor(0.75)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    // the card shows "+N" when rewards don't fit: the tap lists them all here
                                    if let o = store.state.orders.first(where: { $0.id == line.order }) {
                                        let all = OrderCard.entries(o)
                                        if all.count > 2 || UW < 0 {
                                            HStack(spacing: 2) {
                                                ForEach(all, id: \.self) { e in
                                                    HStack(spacing: 0) {
                                                        Sprite(e.icon).frame(width: 15, height: 15)
                                                            .colorMultiply(e.tint == nil ? .white : OrderCard.tintColor(e.tint))
                                                        if let t = e.text { Text(t).font(Theme.font(12)).foregroundColor(Theme.ink).fixedSize() }
                                                    }
                                                }
                                            }
                                            .fixedSize()
                                        }
                                    }
                                }
                                .padding(.horizontal, 10).padding(.vertical, 4)
                                .background(Stretch("panel_paper", corner: 0.25))
                                .padding(.horizontal, 8)
    }
}

/// The whole chain of the tapped item: found tiers shown, the next ones as "?", this one highlighted.
struct ChainRow: View {
    @ObservedObject var store: GameStore
    let item: Item

    var body: some View {
        let tiers = store.game.catalog.chain(item.chain)?.tiers ?? 10
        let found = Set(store.state.discovered)
        GeometryReader { g in
            let sz = min(26, (g.size.width - CGFloat(tiers - 1) * 2) / CGFloat(tiers))
            HStack(spacing: 2) {
                ForEach(0..<tiers, id: \.self) { t in
                    let known = found.contains(Item(item.chain, t).key)
                    ZStack {
                        if known {
                            Sprite(Art.itemName(Item(item.chain, t, item.color))).frame(width: sz - 2, height: sz - 2)
                        } else {
                            Sprite("ic_help").frame(width: sz * 0.6, height: sz * 0.6).opacity(0.6)
                        }
                    }
                    .frame(width: sz, height: sz)
                    .background(RoundedRectangle(cornerRadius: 5).fill(t == item.tier ? Theme.gold.opacity(0.45) : Color.black.opacity(0.07)))
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 26)
        .environment(\.layoutDirection, .leftToRight)
    }
}
