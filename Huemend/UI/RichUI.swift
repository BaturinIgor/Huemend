import SwiftUI
import HueCore

// Shared pieces that make the coin-sink screens feel rich: a painted stage behind the hero art,
// a warm pulsing halo, twinkling stars, reward tiles on wooden slots and coins that fly.
// All art is Igor's (scenes, tile_slot, tile_glow, drip_star, ic_coin); code only places and animates it.

/// A painted scene clipped into a rounded "window" with a gold rim and a soft shade at the bottom,
/// so whatever stands on it (fountain, jar, villagers) reads as standing in the valley.
struct SceneStage<Content: View>: View {
    let scene: String
    let width: CGFloat
    let height: CGFloat
    var focusY: CGFloat = 0.5
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            if let img = Art.ui(scene) {
                Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: width, height: height, alignment: .center)
                    .offset(y: (0.5 - focusY) * height * 0.6)
                    .frame(width: width, height: height).clipped()
            } else {
                Color(red: 0.55, green: 0.75, blue: 0.5)
            }
            LinearGradient(colors: [.clear, .clear, Theme.ink.opacity(0.35)], startPoint: .top, endPoint: .bottom)
            content()
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.gold, lineWidth: 3))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.5), lineWidth: 1).padding(3))
        .shadow(color: Theme.ink.opacity(0.35), radius: 4, y: 3)
    }
}

/// Warm light behind a hero sprite, breathing slowly.
struct HaloGlow: View {
    var color: Color = Color(red: 1, green: 0.9, blue: 0.5)
    let size: CGFloat
    @State private var on = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [color.opacity(0.85), color.opacity(0.35), .clear],
                                 center: .center, startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
            .scaleEffect(on ? 1.08 : 0.92)
            .blendMode(.plusLighter)
            .allowsHitTesting(false)
            .onAppear {
                // r11 heat: a dozen breaths, then the light rests (it used to pulse forever under every pop-up)
                guard !still, !Calm.on, RootView.forcedInsets == nil else { return }
                withAnimation(.easeInOut(duration: 1.6).repeatCount(11, autoreverses: true)) { on = true }
            }
    }
}

/// A few stars that blink in turn around a hero sprite (fixed spots, so it never looks random-noisy).
struct Twinkles: View {
    let size: CGFloat
    var count = 5
    @State private var phase = false
    @Environment(\.accessibilityReduceMotion) private var still

    private static let spots: [(CGFloat, CGFloat, CGFloat)] = [
        (0.18, 0.22, 0.16), (0.82, 0.18, 0.13), (0.9, 0.62, 0.11), (0.1, 0.7, 0.12), (0.55, 0.06, 0.1), (0.35, 0.9, 0.09),
    ]

    var body: some View {
        ZStack {
            ForEach(0..<min(count, Self.spots.count), id: \.self) { i in
                let s = Self.spots[i]
                Sprite("drip_star").frame(width: size * s.2, height: size * s.2)
                    .scaleEffect(phase == (i % 2 == 0) ? 1 : 0.35)
                    .opacity(phase == (i % 2 == 0) ? 1 : 0.3)
                    .position(x: s.0 * size, y: s.1 * size)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .onAppear {
            guard !still, !Calm.on, RootView.forcedInsets == nil else { phase = true; return }
            withAnimation(.easeInOut(duration: 0.9).repeatCount(17, autoreverses: true)) { phase = true }
        }
    }
}

/// One reward on a wooden slot: big icon, outlined amount at the bottom. `next` glows gold and
/// runs a shine, `done` greys out under a tick.
struct RewardTile: View {
    enum Look { case plain, next, done }
    let icon: String
    /// The amount as shown ("120", "×1"); nil shows the icon alone.
    let text: String?
    var size: CGFloat = 52
    var look: Look = .plain
    var beat = 0

    /// `countOne`: show «×1» for chests, packs and the rainbow too (they have no amount of their own).
    init(reward: OrderReward, size: CGFloat = 52, look: Look = .plain, beat: Int = 0, countOne: Bool = false) {
        icon = OrderCard.icon(reward)
        text = OrderCard.amount(reward).map { L10n.num($0, shortFrom: 10_000) } ?? (countOne ? "×1" : nil)
        self.size = size; self.look = look; self.beat = beat
    }

    /// Anything that is not an `OrderReward` (coins, a skin, a generator) on the same wooden slot.
    init(icon: String, text: String?, size: CGFloat = 52, look: Look = .plain, beat: Int = 0) {
        self.icon = icon; self.text = text; self.size = size; self.look = look; self.beat = beat
    }

    var body: some View {
        ZStack {
            Sprite(look == .next ? "tile_glow" : "tile_slot").frame(width: size, height: size)
            Sprite(icon).frame(width: size * 0.68, height: size * 0.68)
                .offset(y: -size * 0.04)
                .saturation(look == .done ? 0.2 : 1).opacity(look == .done ? 0.55 : 1)
            if let text {
                Outlined(text: text, size: max(10, size * 0.26), minScale: 0.6)
                    .frame(width: size * 0.94, alignment: .trailing)
                    .offset(y: size * 0.3)
            }
            if look == .done {
                Sprite("badge_check").frame(width: size * 0.42, height: size * 0.42)
                    .offset(x: size * 0.3, y: -size * 0.3)
            }
            if look == .next { Shine(beat: beat).frame(width: size * 0.9, height: size * 0.9) }
        }
        .frame(width: size, height: size)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// Reduce Motion or Low Power Mode: decorative loops stay still, one-shot moments are kept short.
enum Calm {
    static var on: Bool {
        UIAccessibility.isReduceMotionEnabled || ProcessInfo.processInfo.isLowPowerModeEnabled
    }
}

/// Rays that turn slowly behind a prize (frenzy_burst art): one calm turn of a few seconds, then rest.
struct PrizeRays: View {
    let size: CGFloat
    @State private var turn = false
    @State private var shown = false

    var body: some View {
        // screenshots render before onAppear runs: there the rays are simply there
        let vis = self.shown || RootView.forcedInsets != nil
        Sprite("frenzy_burst").frame(width: size, height: size)
            .rotationEffect(.degrees(turn ? 150 : 0))
            .scaleEffect(vis ? 1 : 0.4).opacity(vis ? 0.9 : 0)
            .allowsHitTesting(false)
            .onAppear {
                guard RootView.forcedInsets == nil, !Calm.on else { shown = true; return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { shown = true }
                withAnimation(.linear(duration: 12)) { turn = true }
            }
    }
}

/// Reward tiles in centred rows that hop in one by one (the lottery's reveal, shared by every chest).
struct RewardBurst: View {
    struct Item: Hashable { let icon: String; let text: String? }
    let items: [Item]
    var tile: CGFloat = 58
    /// The first tile waits this long (the chest opens first).
    var delay: Double = 0.25
    @State private var shown = 0

    static func items(_ rewards: [OrderReward]) -> [Item] {
        rewards.map { Item(icon: OrderCard.icon($0), text: OrderCard.amount($0).map { "+\(L10n.num($0, shortFrom: 10_000))" } ?? "×1") }
    }

    var body: some View {
        // 5 → 3 + 2, 6 → 3 + 3, 7 → 4 + 3: never a lonely tile on its own row
        let perRow = items.count <= 4 ? max(1, items.count) : (items.count + 1) / 2
        let rows = stride(from: 0, to: items.count, by: perRow).map { Array(items[$0..<min($0 + perRow, items.count)]) }
        let vis = RootView.forcedInsets != nil ? items.count : self.shown   // screenshots: everything is out
        VStack(spacing: 6) {
            ForEach(Array(rows.enumerated()), id: \.offset) { r, row in
                HStack(spacing: 6) {
                    ForEach(Array(row.enumerated()), id: \.offset) { c, it in
                        let n = r * perRow + c
                        RewardTile(icon: it.icon, text: it.text, size: tile)
                            .scaleEffect(n < vis ? 1 : 0.2)
                            .opacity(n < vis ? 1 : 0)
                    }
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .onAppear {
            guard RootView.forcedInsets == nil, !Calm.on else { shown = items.count; return }
            for i in 0..<items.count {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay + Double(i) * 0.12) {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.5)) { shown = max(shown, i + 1) }
                    Haptic.light()
                }
            }
        }
    }
}

/// A progress bar from the bar art that fills from the value the player saw last time to the new one,
/// so progress made on the board is noticed when the screen opens. Fills from the leading edge:
/// from the right in Arabic.
struct FillBar: View {
    /// Remembers the last shown fraction per bar for this run of the app.
    private static var seen: [String: Double] = [:]
    let id: String
    let value: Double
    let width: CGFloat
    var height: CGFloat = 16
    var skin = "bar_green"
    var label: String?
    @State private var shown: Double = 0

    var body: some View {
        let v = max(0, min(1, value))
        let cur = RootView.forcedInsets != nil ? v : self.shown   // screenshots render before onAppear
        ZStack(alignment: .leading) {
            Stretch("bar_empty", corner: 0.45)
            Stretch(skin, corner: 0.45)
                .frame(width: max(height * 0.9, width * CGFloat(cur)))
                .opacity(cur > 0.005 ? 1 : 0)
            if let label {
                Outlined(text: label, size: max(10, height * 0.75), minScale: 0.7)
                    .frame(maxWidth: .infinity)
                    .environment(\.layoutDirection, .leftToRight)
            }
        }
        .frame(width: width, height: height)
        .onAppear {
            let from = Self.seen[id] ?? 0
            Self.seen[id] = v
            guard RootView.forcedInsets == nil, !Calm.on, v > from + 0.01 else { shown = v; return }
            shown = min(from, v)
            withAnimation(.easeOut(duration: 0.7).delay(0.25)) { shown = v }
        }
        .onChange(of: v) { nv in
            Self.seen[id] = nv
            withAnimation(.easeOut(duration: 0.4)) { shown = nv }
        }
    }
}

/// Coins that jump from below into a target and vanish: fired once per `trigger` change.
struct CoinFlight: View {
    let trigger: Int
    let from: CGPoint
    let to: CGPoint
    var count = 7
    @State private var go = false
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { i in
                let spread = CGFloat(i - count / 2) * 9
                Sprite("ic_coin").frame(width: 22, height: 22)
                    .rotationEffect(.degrees(go ? Double(200 + i * 40) : 0))
                    .position(go ? CGPoint(x: to.x + spread * 0.4, y: to.y) : CGPoint(x: from.x + spread, y: from.y))
                    .scaleEffect(go ? 0.6 : 1)
                    .opacity(shown ? (go ? 0 : 1) : 0)
                    .animation(.easeIn(duration: 0.55).delay(Double(i) * 0.04), value: go)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _ in
            guard !still else { return }
            go = false; shown = true
            DispatchQueue.main.async { go = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { shown = false; go = false }
        }
    }
}

/// A splash of paint/water that pops once per `trigger` change (paint_burst art).
struct BurstPop: View {
    let trigger: Int
    var sprite = "paint_burst_2"
    let size: CGFloat
    @State private var s: CGFloat = 0.2
    @State private var o: Double = 0

    var body: some View {
        Sprite(sprite).frame(width: size, height: size)
            .scaleEffect(s).opacity(o)
            .allowsHitTesting(false)
            .onChange(of: trigger) { _ in
                // Reduce Motion: no burst (r11)
                guard !UIAccessibility.isReduceMotionEnabled else { return }
                s = 0.3; o = 1
                withAnimation(.easeOut(duration: 0.5)) { s = 1.25 }
                withAnimation(.easeIn(duration: 0.35).delay(0.35)) { o = 0 }
            }
    }
}

/// Wooden ribbon caption used above a section ("Подарки фонтана", "Шансы").
struct SectionRibbon: View {
    let text: String
    var body: some View {
        Outlined(text: text, size: 14)
            .padding(.horizontal, 18).padding(.vertical, 3)
            .background(Stretch("btn_purple", corner: 0.4))
    }
}
