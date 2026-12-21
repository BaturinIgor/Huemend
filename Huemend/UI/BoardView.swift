//
//  BoardView.swift
//  7x9 merge board. One drag gesture for the whole board: the dragged piece keeps the grab point,
//  lands where released; tap = generator / gift / chest / select. Pieces never overlap: each sits in
//  its own cell, the dragged one is lifted above the rest.
//

import SwiftUI
import HueCore

struct BoardView: View {
    @ObservedObject var store: GameStore
    let cell: CGFloat
    @Binding var selected: Int?

    @State private var dragFrom: Int?
    @State private var dragOffset: CGSize = .zero
    @State private var dragging = false
    @State private var settling = false   // a rejected drop is springing back
    @State private var dragGen = 0
    @State private var hoverCell: Int?

    private var cols: Int { store.game.balance.cols }
    private var rows: Int { store.game.balance.rows }

    func center(_ i: Int) -> CGPoint {
        CGPoint(x: (CGFloat(i % cols) + 0.5) * cell, y: (CGFloat(i / cols) + 0.5) * cell)
    }

    func cellAt(_ p: CGPoint) -> Int? {
        let c = Int(floor(p.x / cell)), r = Int(floor(p.y / cell))
        guard c >= 0, c < cols, r >= 0, r < rows else { return nil }
        return r * cols + c
    }

    var body: some View {
        let cells = store.state.cells
        ZStack(alignment: .topLeading) {
            // tiles
            ForEach(0..<(cols * rows), id: \.self) { i in
                tile(i, cells[i])
                    .frame(width: cell, height: cell)
                    .position(center(i))
            }
            // hint glow under a mergeable pair (idle)
            ForEach(store.hintPair, id: \.self) { i in
                Sprite("tile_glow").frame(width: cell, height: cell).position(center(i))
                    .opacity(store.idleBeat % 2 == 0 ? 0.95 : 0.35)
                    .animation(.easeInOut(duration: 1.6), value: store.idleBeat)
            }
            // cells an order asks for, lit gold after a tap on the order card
            ForEach(store.focusCells, id: \.self) { i in
                Sprite("tile_glow").frame(width: cell * 1.15, height: cell * 1.15).position(center(i))
                    .colorMultiply(Color(red: 1, green: 0.85, blue: 0.3))
                    .opacity(store.idleBeat % 2 == 0 ? 1 : 0.6)
                    .animation(.easeInOut(duration: 0.5), value: store.idleBeat)
                    .transition(.opacity)
            }
            // a small tick on every board item that some order is asking for (genre staple)
            ForEach(wantedCells(cells), id: \.self) { i in
                // big enough to read at a glance (Igor: "ticks must be bigger")
                Sprite("order_check").frame(width: cell * 0.5, height: cell * 0.5)
                    .position(x: center(i).x + cell * 0.27, y: center(i).y + cell * 0.27)
                    .zIndex(15)
                    .allowsHitTesting(false)
            }
            // pieces
            ForEach(0..<(cols * rows), id: \.self) { i in
                if let p = cells[i], !store.hidden.contains(i) {
                    PieceView(piece: p, size: cell, pop: store.pops[i] ?? 0, beat: store.idleBeat,
                              hint: store.hintPair.contains(i), lifted: dragFrom == i && dragging,
                              selected: selected == i, index: i,
                              // r7: one "Lv N" per locked row (the middle box), not seven
                              boxLevel: i % cols == cols / 2 ? store.game.boxLevel(i) : nil)
                        .equatable()
                        .frame(width: cell, height: cell)
                        .position(center(i))
                        .offset(dragFrom == i ? dragOffset : .zero)
                        .zIndex(dragFrom == i ? 10 : 1)
                }
            }
            // tutorial spotlight: everything but the target dims, the target glows and bounces
            let focus = store.tutorialFocus
            if !focus.isEmpty {
                ForEach(0..<(cols * rows), id: \.self) { i in
                    if !focus.contains(i) {
                        Color.black.opacity(0.16).frame(width: cell, height: cell).position(center(i))
                            .allowsHitTesting(false)
                    }
                }
                .zIndex(12)
                ForEach(focus, id: \.self) { i in
                    TutorialPulse(size: cell).position(center(i)).zIndex(0.5).allowsHitTesting(false)
                }
            }
            // effects
            ForEach(store.fx) { f in
                FXView(fx: f, size: cell) { store.fxDone(f.id) }
                    .position(center(f.cell))
                    // paint splashes go UNDER the pieces so the new item stays visible on top of its colour
                    .zIndex(f.isPaint ? 0.8 : 20)
                    .allowsHitTesting(false)
            }
            ForEach(store.floats) { f in
                FloatTextView(item: f) { store.floatDone(f.id) }
                    .position(x: center(f.cell).x, y: center(f.cell).y - cell * 0.4)
                    .zIndex(21)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: cell * CGFloat(cols), height: cell * CGFloat(rows))
        .contentShape(Rectangle())
        .gesture(drag)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func tile(_ i: Int, _ p: Piece?) -> some View {
        // Light, quiet cells (the items are the stars, not the floor): one tile, a soft checker by opacity.
        let dark = (i / cols + i % cols) % 2 == 1
        ZStack {
            // flat, quiet cells like the genre leaders: the items are the picture, the floor is not
            // r7 (UX + art review): a clear two-tone jade checker so pastel items pop off the floor
            Sprite(dark ? "cell_dark" : "cell_light")
                .colorMultiply(dark ? Color(red: 0.62, green: 0.86, blue: 0.82) : Color(red: 0.80, green: 0.95, blue: 0.91))
            if case .generator? = p {
                // generators stand on a warm gold tile with a soft glow (Igor: "generators must stand out")
                Sprite("cell_light").colorMultiply(Color(red: 1, green: 0.82, blue: 0.4))
                Sprite("tile_glow").colorMultiply(Color(red: 1, green: 0.85, blue: 0.35)).opacity(0.7)
            }
            if hoverCell == i, dragging, let from = dragFrom, from != i {
                Sprite(canDrop(from, i) ? "tile_ok" : "tile_glow").opacity(0.9)
            }
            if selected == i { Sprite("tile_glow") }
        }
        .padding(cell * 0.02)
    }

    private func wantedCells(_ cells: [Piece?]) -> [Int] {
        let needs = store.state.orders.flatMap(\.needs)
        guard !needs.isEmpty else { return [] }
        return cells.indices.filter { i in
            guard i != dragFrom, case .item(let it)? = cells[i] else { return false }
            return needs.contains { $0.sameKind(it) }
        }
    }

    private func canDrop(_ from: Int, _ to: Int) -> Bool {
        guard let a = store.state.cells[from] else { return false }
        guard let b = store.state.cells[to] else { return true }
        switch (a, b) {
        case (.item(let x), .item(let y)): return x.sameKind(y)
        case (.item(let x), .visitor(let v)): return x.sameKind(v.wants)
        case (.item(let x), .fog(1, .item(let y)?)): return x.sameKind(y)
        case (.generator(let x), .generator(let y)): return x == y
        case (.gift(let x), .gift(let y)): return x == y
        case (.chest(let k1, let t1), .chest(let k2, let t2)): return k1 == k2 && t1 == t2
        case (.rainbow, .item): return true
        default: return false
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { v in
                if settling { settling = false; dragGen += 1; reset() }  // a new drag cuts the spring-back
                if dragFrom == nil, let c = cellAt(v.startLocation), let p = store.state.cells[c], p.isMovable {
                    dragFrom = c
                }
                let dist = hypot(v.translation.width, v.translation.height)
                if dist > 8, dragFrom != nil {
                    if !dragging { dragging = true; Haptic.light(); Sound.play(.flip, pitch: 3, volume: 0.45) }
                    dragOffset = v.translation
                    hoverCell = cellAt(v.location)
                }
            }
            .onEnded { v in
                defer { hoverCell = nil }
                guard let start = cellAt(v.startLocation) else { reset(); return }
                if !dragging {
                    reset()
                    tapped(start)
                    return
                }
                let from = dragFrom ?? start
                if let to = cellAt(v.location), to != from {
                    // suck-in: the piece snaps onto the target cell first, then the move lands
                    let a = center(from), b = center(to)
                    withAnimation(.easeIn(duration: 0.07)) { dragOffset = CGSize(width: b.x - a.x, height: b.y - a.y) }
                    settling = true
                    let gen = dragGen
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) {
                        guard gen == dragGen, settling else { return }
                        settling = false
                        let before = store.state.cells[from]
                        store.move(from, to)
                        if store.state.cells[from] == before {
                            springBack(0.35)
                            return
                        }
                        selected = store.state.cells[to] != nil ? to : nil
                        reset()
                    }
                } else {
                    springBack(0.3)
                }
            }
    }

    private func springBack(_ t: Double) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { dragOffset = .zero }
        settling = true
        let gen = dragGen
        DispatchQueue.main.asyncAfter(deadline: .now() + t) {
            guard gen == dragGen, settling else { return }
            settling = false
            reset()
        }
    }

    private func reset() {
        dragFrom = nil
        dragOffset = .zero
        dragging = false
    }

    private func tapped(_ c: Int) {
        guard let p = store.state.cells[c] else { selected = nil; return }
        switch p {
        case .generator, .gift, .chest, .bubble:
            selected = c
            store.tap(c)
        case .item, .rainbow, .visitor, .pinata, .fog:
            selected = (selected == c) ? nil : c
            store.bump(c)
            Sound.play(.click, volume: 0.5)
        }
    }
}

/// One piece. Squashes and springs on `pop`, generators wobble on the idle beat, hinted pairs breathe.
struct PieceView: View {
    let piece: Piece
    let size: CGFloat
    let pop: Int
    let beat: Int
    let hint: Bool
    let lifted: Bool
    let selected: Bool
    var index = 0
    /// Level a closed box opens at (nil = already open to merges).
    var boxLevel: Int? = nil

    @State private var scale: CGFloat = 1
    @State private var tilt: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if lifted {
                Ellipse().fill(Color.black.opacity(0.18)).frame(width: size * 0.6, height: size * 0.18).offset(y: size * 0.38)
            }
            content
        }
        .scaleEffect(scale * (lifted ? 1.15 : 1) * (hint && beat % 2 == 0 ? 1.06 : 1) * breath)
        .rotationEffect(.degrees(tilt))
        .animation(.easeInOut(duration: 1.2), value: hint && beat % 2 == 0)
        .animation(.easeInOut(duration: 1.8), value: breath)
        .animation(.spring(response: 0.25, dampingFraction: 0.6), value: lifted)
        .onChange(of: pop) { _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { scale = 1.28 }
            DispatchQueue.main.async {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.42)) { scale = 1 }
            }
        }
        .onChange(of: beat) { b in
            // ready generators wiggle every other beat: "tap me" (not with Reduce Motion)
            guard case .generator = piece, !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.12)) { tilt = 6 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { withAnimation(.easeInOut(duration: 0.12)) { tilt = -5 } }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) { withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) { tilt = 0 } }
        }
    }

    /// Idle life: items "breathe" a little, staggered across the board, on the 4 s beat (no per-frame loop).
    private var breath: CGFloat {
        if reduceMotion { return 1 }
        switch piece {
        case .item, .gift, .chest, .rainbow: return (beat + index) % 3 == 0 ? 1.035 : 1
        default: return 1
        }
    }

    @ViewBuilder
    private var content: some View {
        switch piece {
        case .fog(let layers, let hidden):
            if layers >= 2 {
                // far cells: a closed gift box, what is inside stays a surprise
                ZStack(alignment: .bottom) {
                    Sprite("lock_box").frame(width: size * 0.9, height: size * 0.9)
                    if let lv = boxLevel {
                        // the box opens by level: a goal for the coming days
                        // plain text on a dark chip: up to 27 boxes, so no 4-shadow outline here (r6 perf)
                        Text(L10n.t("lvl", lv)).font(Theme.font(max(12, size * 0.2))).foregroundColor(Theme.gold)
                            .lineLimit(1).minimumScaleFactor(0.55)
                            .fixedSize()
                            .padding(.horizontal, 4)
                            .background(Capsule().fill(Theme.ink.opacity(0.55)))
                            .offset(y: -size * 0.02)
                    }
                }
            } else if let h = hidden, let n = Art.pieceName(h) {
                // near cells: the real piece frozen in ice, so the player wants it
                ZStack {
                    Sprite(n).frame(width: size * 0.74, height: size * 0.74).saturation(0.85)
                    Sprite("lock_ice").frame(width: size * 0.98, height: size * 0.98)
                }
            } else {
                Sprite("lock_ice").frame(width: size * 0.98, height: size * 0.98)
            }
        case .bubble(let it, _):
            // a copy of the fresh merge in a soap bubble: tap to keep it for gems, or it pops in a minute
            ZStack(alignment: .bottom) {
                Sprite(Art.itemName(it)).frame(width: size * 0.66, height: size * 0.66)
                    .frame(width: size, height: size)
                Sprite("merge_bubble").frame(width: size * 0.98, height: size * 0.98)
                    .frame(width: size, height: size)
                    .scaleEffect(beat % 2 == 0 ? 1.04 : 0.97)
                    .animation(.easeInOut(duration: 1.2), value: beat)
                HStack(spacing: 1) {
                    Sprite("ic_gem").frame(width: size * 0.22, height: size * 0.22)
                    Outlined(text: "\(Game.bubblePrice(it))", size: max(9, size * 0.2))
                }
                .padding(.horizontal, 3)
                .background(Capsule().fill(Theme.ink.opacity(0.5)))
            }
        case .visitor(let v):
            ZStack(alignment: .topTrailing) {
                Sprite("visitor_\(v.kind)").frame(width: size * 0.84, height: size * 0.84)
                ZStack {
                    Sprite("merge_bubble")
                    Sprite(Art.itemName(v.wants)).padding(size * 0.06)
                }
                .frame(width: size * 0.5, height: size * 0.5)
                .offset(x: size * 0.1, y: -size * 0.12)
            }
        case .pinata(let hits):
            ZStack(alignment: .bottomTrailing) {
                Sprite("pinata").frame(width: size * 0.9, height: size * 0.9)
                Outlined(text: "\(hits)", size: size * 0.24)
            }
        case .item(let it):
            ZStack {
                Sprite(Art.itemName(it)).frame(width: size * 0.94, height: size * 0.94)
                // sparkles from tier 5 (was 7), staggered per cell so the board twinkles, not blinks
                if it.tier >= 4 { Sparkle(size: size, beat: beat + index) }
            }
        default:
            if let n = Art.pieceName(piece) {
                ZStack(alignment: .bottomLeading) {
                    Sprite(n).frame(width: size * 0.94, height: size * 0.94)
                    switch piece {
                    case .generator:
                        // genre cue: "tap me, costs energy"
                        Sprite("ic_energy").frame(width: size * 0.34, height: size * 0.34)
                            .offset(x: size * 0.02, y: -size * 0.02)
                    case .chest, .gift, .rainbow:
                        Sparkle(size: size, beat: beat + index).frame(width: size * 0.94, height: size * 0.94)
                    default:
                        EmptyView()
                    }
                }
            }
        }
    }
}

/// Twinkle on rare items: one star blinks on the idle beat (cheap: no endless animation).
struct Sparkle: View {
    let size: CGFloat
    let beat: Int
    var body: some View {
        Sprite("ic_star")
            .frame(width: size * 0.22, height: size * 0.22)
            .offset(x: size * 0.3, y: -size * 0.3)
            .scaleEffect(beat % 2 == 0 ? 1 : 0.3)
            .opacity(beat % 2 == 0 ? 1 : 0)
            .animation(.spring(response: 0.4, dampingFraction: 0.5), value: beat)
    }
}

/// Burst / poof / lucky ring: a handful of sprites flying out and fading, then removed.
struct FXView: View {
    let fx: BoardFX
    let size: CGFloat
    let done: () -> Void
    @State private var t: CGFloat = 0

    var body: some View {
        ZStack {
            switch fx.kind {
            case .burst(let big):
                Sprite("tile_glow").frame(width: size, height: size)
                    .scaleEffect(0.8 + t * (big ? 0.9 : 0.5)).opacity(Double(1 - t) * 0.9)
                ForEach(0..<(big ? 10 : 6), id: \.self) { k in
                    let n = big ? 10 : 6
                    let a = Double(k) / Double(n) * 2 * .pi + 0.3
                    Sprite("ic_star")
                        .frame(width: size * (big ? 0.26 : 0.2), height: size * (big ? 0.26 : 0.2))
                        .offset(x: cos(a) * size * (big ? 0.95 : 0.7) * t, y: sin(a) * size * (big ? 0.95 : 0.7) * t)
                        .scaleEffect(1 - t * 0.6)
                        .opacity(Double(1 - t))
                }
            case .paint(let color, let big):
                PaintBurst(color: color, size: size * (big ? 1.7 : 1.35))
            case .poof:
                Sprite("lock_ice").frame(width: size, height: size).scaleEffect(0.6 + t * 0.9).opacity(Double(0.9 - t))
            case .lucky, .ring:
                Sprite("tile_glow").frame(width: size, height: size).scaleEffect(1 + t * 1.2).opacity(Double(1 - t))
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) { t = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { done() }
        }
    }
}

struct FloatTextView: View {
    let item: FloatText
    let done: () -> Void
    @State private var scale: CGFloat = 0.5
    @State private var y: CGFloat = 0
    @State private var alpha: Double = 1
    var body: some View {
        Outlined(text: item.text, size: 22, color: item.gold ? Color(red: 1, green: 0.86, blue: 0.3) : .white)
            .scaleEffect(scale)
            .offset(y: y)
            .opacity(alpha)
            .onAppear {
                // pop in, drift up, hold, fade: three phases instead of one linear tween
                withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) { scale = 1.15 }
                withAnimation(.easeOut(duration: 1.1)) { y = -44 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) { withAnimation(.easeIn(duration: 0.35)) { alpha = 0 } }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.15) { done() }
            }
    }
}


/// Glow ring that keeps pulsing only while a tutorial step waits for the player.
struct TutorialPulse: View {
    let size: CGFloat
    @State private var on = false
    var body: some View {
        Sprite("tile_glow")
            .frame(width: size * 1.15, height: size * 1.15)
            .scaleEffect(on ? 1.12 : 0.92)
            .opacity(on ? 1 : 0.55)
            // r11 heat: 30 beats (18 s) and the ring stays lit; it used to pulse for as long as the step waited
            .onAppear { withAnimation(.easeInOut(duration: 0.6).repeatCount(31, autoreverses: true)) { on = true } }
    }
}

extension PieceView: Equatable {
    /// What the idle beat actually changes for this piece. r5 perf: comparing the raw beat made all
    /// 63 cells rebuild every 4 s; ice/boxes, visitors and the pinata never use it, items only flip
    /// their breath/twinkle, so most pieces now compare equal.
    var beatPhase: Int {
        let h = hint ? beat % 2 : 0
        switch piece {
        case .generator: return beat
        case .bubble: return beat % 2
        case .item(let it):
            let breathOn = (beat + index) % 3 == 0 ? 1 : 0
            let twinkle = it.tier >= 4 ? (beat + index) % 2 : 0
            return breathOn + 2 * twinkle + 4 * h
        case .gift, .chest, .rainbow:
            return ((beat + index) % 3 == 0 ? 1 : 0) + 2 * ((beat + index) % 2) + 4 * h
        default: return h
        }
    }

    /// Lets SwiftUI skip pieces whose inputs did not change when any store value is published.
    static func == (a: PieceView, b: PieceView) -> Bool {
        a.piece == b.piece && a.size == b.size && a.pop == b.pop && a.beatPhase == b.beatPhase &&
        a.hint == b.hint && a.lifted == b.lifted && a.selected == b.selected && a.index == b.index && a.boxLevel == b.boxLevel
    }
}


/// Paint splash in 4 drawn frames (Gemini sheet, white paint) tinted to the item's colour.
struct PaintBurst: View {
    let color: Color
    let size: CGFloat
    @State private var frame = 0
    @State private var grow: CGFloat = 0.6
    @State private var fade: Double = 1

    var body: some View {
        Sprite("paint_burst_\(frame)")
            .colorMultiply(color)
            .saturation(1.25)
            .frame(width: size, height: size)
            .scaleEffect(grow)
            .opacity(fade)
            .allowsHitTesting(false)
            .onAppear {
                // r5 juice: 0.09 s a frame, hold the full splash, then fade out softly
                withAnimation(.easeOut(duration: 0.25)) { grow = 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) { frame = 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { frame = 2 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.40) { withAnimation(.easeIn(duration: 0.22)) { fade = 0 } }
            }
    }
}
