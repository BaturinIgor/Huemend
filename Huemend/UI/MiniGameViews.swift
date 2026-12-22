//
//  MiniGameViews.swift
//  Mini-game of the week (Plum's trail, paint wheel, paint drop): brushes, bets, the game
//  board itself, shared milestones and the odds table (shown in the game, App Store 3.1.1).
//

import SwiftUI
import HueCore

enum PrizeUI {
    static func icon(_ p: Prize) -> String {
        switch p {
        case .coins: return "ic_coin"
        case .energy: return "ic_energy"
        case .gems: return "ic_gem"
        case .chest(let k, let t): return "chest_\(k.rawValue)_\(t)"
        case .pack(let k): return "pack_\(PackKind.allCases.firstIndex(of: k) ?? 0)"
        case .gift(let t): return "gift_\(min(3, t))"
        case .brushes: return "brush_3"
        case .luck: return "lucky_clover"
        case .jackpot: return "ic_crown"
        }
    }

    static func amount(_ p: Prize, bet: Int = 1) -> String {
        switch p {
        case .coins(let n), .energy(let n), .gems(let n), .brushes(let n): return "+\(L10n.num(n * bet))"
        case .jackpot: return L10n.num(MiniGames.jackpotEnergy * bet)
        case .chest: return (bet == 2 || bet == 5) ? "×2" : ""
        case .gift: return bet == 5 ? "×2" : ""
        case .pack, .luck: return bet > 1 ? "×\(bet)" : ""
        }
    }
}

/// HUD button: brushes for the mini-game of the week.
struct MiniButton: View {
    @ObservedObject var store: GameStore
    @State private var bounce: CGFloat = 1

    var body: some View {
        Button { Sound.play(.click); store.present(.miniGame) } label: {
            Sprite("brush_1").frame(width: 26, height: 26)
                .frame(width: 36, height: 36)
                .background(Stretch("btn_round_ring"))
                .overlay(alignment: .bottom) { Outlined(text: "\(store.state.brushes)", size: 12).offset(y: 6) }
                .overlay(alignment: .topTrailing) {
                    if store.state.brushes > 0 {
                        Sprite("badge_dot").frame(width: 12, height: 12).offset(x: 3, y: -3)
                    }
                }
        }
        .buttonStyle(Squish())
        .scaleEffect(bounce)
        .onChange(of: store.hudBump["mini"] ?? 0) { _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { bounce = 1.35 }
            DispatchQueue.main.async { withAnimation(.spring(response: 0.35, dampingFraction: 0.35)) { bounce = 1 } }
        }
        .hudAnchor("mini")
        .accessibilityLabel(L10n.t("mg.\(store.game.currentMiniGame.rawValue)"))
    }
}

struct MiniGamePopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @State private var bet = 1
    @State private var busy = false
    @State private var showOdds = false
    @State private var prize: (String, String)?
    @State private var prizeShown = false
    // wheel
    @State private var angle: Double = 0
    // drip
    @State private var drop = CGPoint(x: 0.5, y: 0.2)
    @State private var dropVisible = false
    // trail
    @State private var dice = (3, 4)
    @State private var diceSpin: Double = 0
    @State private var tokenCell: Int?

    private var kind: MiniGame { store.game.currentMiniGame }

    var body: some View {
        let s = store.state
        let inner = width - 48
        let boardH = min(inner * (kind == .wheel ? 0.92 : 1.25), PopupHost.compact ? 215 : 330)
        PopupCard(title: L10n.t("mg.\(kind.rawValue)"), width: width, close: { store.finishMini(); store.overlay = nil }) {
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Sprite("brush_1").frame(width: 22, height: 22)
                        Outlined(text: "\(s.brushes)", size: 17)
                    }
                    .padding(.horizontal, 10).frame(height: 32)
                    .background(Stretch("counter_plate", corner: 0.45))
                    Spacer(minLength: 0)
                    Button { Sound.play(.click); withAnimation(.easeInOut(duration: 0.2)) { showOdds.toggle() } } label: {
                        HStack(spacing: 4) {
                            Sprite(showOdds ? "btn_back" : "ic_odds").frame(width: 22, height: 22)
                            Outlined(text: L10n.t(showOdds ? "mg.back" : "mg.odds"), size: 13)
                        }
                        .padding(.horizontal, 10).frame(height: 32)
                        .background(Stretch("btn_blue", corner: 0.4))
                    }
                    .buttonStyle(Squish())
                    .disabled(busy)
                }
                .environment(\.layoutDirection, .leftToRight)

                ZStack {
                    if showOdds {
                        VStack(spacing: 4) {
                            OddsTable(kind: kind, width: inner, trailPos: s.trailPos)
                            if kind != .trail {
                                Text(L10n.t("mg.pity", max(1, MiniGames.jackpotPity - s.playsSinceJackpot)))
                                    .font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.8))
                            }
                        }
                        .transition(.opacity)
                    } else {
                        board(inner: inner, height: boardH).transition(.opacity)
                    }
                    if let prize, prizeShown {
                        VStack(spacing: 2) {
                            Sprite(prize.0).frame(width: 72, height: 72)
                            if !prize.1.isEmpty { Outlined(text: prize.1, size: 24, color: Theme.gold) }
                        }
                        .padding(12)
                        .background(Stretch("panel_paper", corner: 0.3))
                        .transition(.scale(scale: 0.2).combined(with: .opacity))
                    }
                }
                .frame(width: inner, height: boardH)

                // bets ×1 ×2
                HStack(spacing: 6) {
                    ForEach(MiniGames.bets, id: \.self) { b in
                        Button { Sound.play(.click); bet = b } label: {
                            Outlined(text: "×\(b)", size: 16)
                                .frame(width: (inner - 18) / 4, height: 30)
                                .background(Stretch(bet == b ? "tab_on" : "tab_off", corner: 0.4))
                        }
                        .buttonStyle(Squish())
                        .disabled(busy)
                        .opacity(s.brushes >= b || bet == b ? 1 : 0.5)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)

                let can = s.brushes >= bet && !busy
                ArtButton(title: L10n.t("mg.play.\(kind.rawValue)") + "  \u{2066}-\(bet)\u{2069}", skin: "btn_green", icon: "brush_1",
                          size: 18, enabled: can) { play(inner: inner, height: boardH) }
                if s.brushes < bet && !busy {
                    Text(L10n.t("mg.nobrushes")).font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.75))
                }
                milestone(inner: inner)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Autoplay.playNotice)) { _ in play(inner: inner, height: boardH) }
    }

    // MARK: boards

    @ViewBuilder private func board(inner: CGFloat, height: CGFloat) -> some View {
        switch kind {
        case .wheel: wheel(size: height)
        case .drip: dripBoard(w: inner, h: height)
        case .trail: trail(w: inner, h: height)
        }
    }

    private func wheel(size: CGFloat) -> some View {
        let n = Wheel.sectors.count
        return ZStack {
            ZStack {
                Sprite("wheel_disc")
                // Igor's golden slice (Dec 22) lies under the rarest prize
                let grand = Wheel.sectors.indices.min { Wheel.sectors[$0].weight < Wheel.sectors[$1].weight } ?? 0
                let rad: CGFloat = size * 0.41
                // the art keeps its own proportions; a wedge mask trims it to the sector's angle
                Sprite("wheel_grand")
                    .frame(width: rad, height: rad)
                    .mask(Wedge(half: Double.pi / Double(n)))
                    .offset(y: -rad / 2)
                    .rotationEffect(.degrees(Double(grand) * 360 / Double(n)))
                ForEach(0..<n, id: \.self) { i in
                    let p = Wheel.sectors[i].prize
                    VStack(spacing: 0) {
                        Sprite(PrizeUI.icon(p))
                            .frame(width: size * 0.12, height: size * 0.12)
                        let a = PrizeUI.amount(p)
                        if !a.isEmpty { Outlined(text: a, size: max(9, size * 0.04)) }
                    }
                        .rotationEffect(.degrees(-Double(i) * 360 / Double(n)))
                        .offset(y: -size * 0.3)
                        .rotationEffect(.degrees(Double(i) * 360 / Double(n)))
                }
                Sprite("wheel_paw").frame(width: size * 0.2, height: size * 0.2)
            }
            .frame(width: size * 0.9, height: size * 0.9)
            .rotationEffect(.degrees(angle))
            Sprite("wheel_pointer")
                .frame(width: size * 0.12, height: size * 0.24)
                .rotationEffect(.degrees(180))
                .offset(y: -size * 0.44)
        }
        .frame(width: size, height: size)
    }

    /// Peg rows and cups as fractions of the drip board art (756×1344).
    private static func pegX(row r: Int, rights k: Int) -> CGFloat { (197 + (CGFloat(k) - CGFloat(r) / 2) * 39) / 394 }
    private static func pegY(row r: Int) -> CGFloat { (187 + CGFloat(r) * 41.6) / 700 }
    private static func cupX(_ slot: Int) -> CGFloat { (47 + CGFloat(slot) * 30) / 394 }

    private func dripBoard(w: CGFloat, h: CGFloat) -> some View {
        // the art is 9:16; show it whole, centred
        let bw = min(w, h * 394 / 700), bh = bw * 700 / 394
        return ZStack(alignment: .topLeading) {
            Sprite("drip_board").frame(width: bw, height: bh)
            // what each cup pays (the gold and crystal cups are drawn as the jackpot and diamond pack)
            ForEach(1..<(Drip.slots.count - 1), id: \.self) { k in
                Sprite(PrizeUI.icon(Drip.slots[k]))
                    .frame(width: bw * 0.065, height: bw * 0.065)
                    .position(x: Self.cupX(k) * bw, y: bh * 0.9)
            }
            if dropVisible {
                Sprite("drip_rainbow")
                    .frame(width: bw * 0.1, height: bw * 0.1)
                    .position(x: drop.x * bw, y: drop.y * bh - bw * 0.03)
            }
        }
        .frame(width: bw, height: bh)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    /// Stone centres of the trail board art, start at the bottom, then clockwise.
    static let trailCells: [CGPoint] = [
        (0.500, 0.783), (0.350, 0.771), (0.236, 0.739), (0.152, 0.689), (0.109, 0.623), (0.127, 0.557),
        (0.168, 0.493), (0.145, 0.426), (0.117, 0.360), (0.162, 0.296), (0.249, 0.247), (0.368, 0.217),
        (0.500, 0.207), (0.629, 0.217), (0.749, 0.247), (0.838, 0.296), (0.883, 0.360), (0.858, 0.426),
        (0.838, 0.493), (0.873, 0.557), (0.888, 0.623), (0.850, 0.689), (0.761, 0.739), (0.650, 0.771)
    ].map { CGPoint(x: $0.0, y: $0.1) }

    private func trail(w: CGFloat, h: CGFloat) -> some View {
        let bw = min(w, h * 394 / 700), bh = bw * 700 / 394
        let pos = tokenCell ?? store.state.trailPos
        return ZStack(alignment: .topLeading) {
            Sprite("trail_board").frame(width: bw, height: bh)
            ForEach(0..<Trail.cells.count, id: \.self) { i in
                let c = Self.trailCells[i]
                Sprite(PrizeUI.icon(Trail.cells[i]))
                    .frame(width: bw * 0.085, height: bw * 0.085)
                    .position(x: c.x * bw, y: c.y * bh)
            }
            let c = Self.trailCells[pos % Self.trailCells.count]
            Sprite("trail_token")
                .frame(width: bw * 0.14, height: bw * 0.16)
                .position(x: c.x * bw, y: c.y * bh - bw * 0.06)
                .animation(.spring(response: 0.25, dampingFraction: 0.6), value: pos)
            HStack(spacing: 8) {
                Sprite("dice_\(dice.0)").frame(width: bw * 0.16, height: bw * 0.16).rotationEffect(.degrees(diceSpin))
                Sprite("dice_\(dice.1)").frame(width: bw * 0.16, height: bw * 0.16).rotationEffect(.degrees(-diceSpin))
            }
            .position(x: bw * 0.5, y: bh * 0.5)
        }
        .frame(width: bw, height: bh)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .environment(\.layoutDirection, .leftToRight)
    }

    private func milestone(inner: CGFloat) -> some View {
        let s = store.state
        let n = s.playMilestones
        let from = n == 0 ? 0 : MiniGames.milestone(n - 1)
        let to = MiniGames.milestone(n)
        let frac = Double(s.playsTotal - from) / Double(max(1, to - from))
        return HStack(spacing: 6) {
            ZStack(alignment: .leading) {
                Stretch("bar_empty", corner: 0.45)
                Stretch("bar_gold", corner: 0.45)
                    .frame(width: max(14, (inner - 50) * CGFloat(min(1, max(0, frac)))))
                    .opacity(frac > 0.01 ? 1 : 0)
                Outlined(text: L10n.t("mg.milestone", s.playsTotal, to), size: 12).frame(maxWidth: .infinity)
            }
            .frame(width: inner - 50, height: 18)
            Sprite("ms_gift").frame(width: 40, height: 40)
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    // MARK: play

    private func play(inner: CGFloat, height: CGFloat) {
        guard !busy, let ev = store.playMini(bet: bet) else { return }
        busy = true
        prizeShown = false
        Haptic.light()
        switch ev {
        case .wheelSpun(let sector, let b):
            let n = Double(Wheel.sectors.count)
            let target = -Double(sector) * 360 / n
            let base = (angle / 360).rounded(.down) * 360
            Sound.play(.tick)
            withAnimation(.timingCurve(0.15, 0.6, 0.25, 1, duration: 3.2)) { angle = base + 360 * 5 + target }
            // ticks while it slows down
            for t in stride(from: 0.2, to: 2.9, by: 0.22) {
                DispatchQueue.main.asyncAfter(deadline: .now() + t * t / 2.6 + t * 0.3) { Sound.play(.tick, volume: 0.5) }
            }
            finish(after: 3.3, prize: Wheel.sectors[sector].prize, bet: b)
        case .paintDropped(let path, let slot, let b):
            dropVisible = true
            drop = CGPoint(x: 0.5, y: 0.2)
            var k = 0
            for (r, right) in path.enumerated() {
                let x = Self.pegX(row: r, rights: k), y = Self.pegY(row: r)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18 * Double(r + 1)) {
                    withAnimation(.easeIn(duration: 0.17)) { drop = CGPoint(x: x, y: y) }
                    Sound.play(.pop, pitch: Float(r % 5), volume: 0.35)
                }
                if right { k += 1 }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18 * Double(path.count + 1)) {
                withAnimation(.easeIn(duration: 0.25)) { drop = CGPoint(x: Self.cupX(slot), y: 0.89) }
            }
            finish(after: 0.18 * Double(path.count + 1) + 0.35, prize: Drip.slots[slot], bet: b) { dropVisible = false }
        case .diceRolled(let a, let b2, let b, let cell):
            Sound.play(.hop)
            withAnimation(.easeOut(duration: 0.6)) { diceSpin += 720 }
            for i in 0..<5 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1 * Double(i)) { dice = (Int.random(in: 1...6), Int.random(in: 1...6)) }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { dice = (a, b2) }
            let start = tokenCell ?? (cell - a - b2 + Trail.cells.count * 2) % Trail.cells.count
            tokenCell = start
            let steps = a + b2
            for i in 1...steps {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7 + 0.16 * Double(i)) {
                    tokenCell = (start + i) % Trail.cells.count
                    Sound.play(.hop, volume: 0.4)
                }
            }
            finish(after: 0.8 + 0.16 * Double(steps), prize: Trail.cells[cell], bet: b) { tokenCell = nil }
        default:
            busy = false
        }
    }

    private func finish(after t: Double, prize p: Prize, bet b: Int, then: (() -> Void)? = nil) {
        DispatchQueue.main.asyncAfter(deadline: .now() + t) {
            prize = (PrizeUI.icon(p), PrizeUI.amount(p, bet: b))
            withAnimation(.spring(response: 0.4, dampingFraction: 0.55)) { prizeShown = true }
            store.finishMini()
            Haptic.success()
            then?()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                withAnimation(.easeOut(duration: 0.25)) { prizeShown = false }
                busy = false
            }
        }
    }
}

/// Odds of every prize, as the core computes them.
struct OddsTable: View {
    let kind: MiniGame
    let width: CGFloat
    var trailPos = 0

    var body: some View {
        let rows: [(Prize, Double)] = {
            switch kind {
            case .wheel: return Wheel.odds.map { ($0.prize, $0.percent) }
            case .drip: return Drip.odds.map { ($0.prize, $0.percent) }
            case .trail:
                // two dice from where the token stands: the 11 stones it can reach this roll
                let n = Trail.cells.count
                return (2...12).map { sum -> (Prize, Double) in
                    let ways = 6 - abs(sum - 7)
                    return (Trail.cells[(trailPos + sum) % n], Double(ways) * 100 / 36)
                }
            }
        }()
        let cols = 2
        LazyVGrid(columns: Array(repeating: GridItem(.fixed((width - 8) / CGFloat(cols)), spacing: 4), count: cols), spacing: 3) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                HStack(spacing: 4) {
                    Sprite(PrizeUI.icon(r.0)).frame(width: 22, height: 22)
                    Text(PrizeUI.amount(r.0)).font(Theme.font(12)).foregroundColor(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    Text(r.1 < 1 ? String(format: "%.1f%%", r.1) : String(format: "%.0f%%", r.1))
                        .font(Theme.font(12)).foregroundColor(Theme.ink).lineLimit(1)
                }
                .padding(.horizontal, 6).frame(height: 24)
                .background(Stretch("panel_paper", corner: 0.3))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// A wedge with its tip at the bottom centre of the frame, `half` radians to each side.
struct Wedge: Shape {
    let half: Double
    func path(in r: CGRect) -> Path {
        var p = Path()
        let tip = CGPoint(x: r.midX, y: r.maxY)
        p.move(to: tip)
        p.addArc(center: tip, radius: r.height * 1.05, startAngle: .radians(-Double.pi / 2 - half),
                 endAngle: .radians(-Double.pi / 2 + half), clockwise: false)
        p.closeSubpath()
        return p
    }
}
