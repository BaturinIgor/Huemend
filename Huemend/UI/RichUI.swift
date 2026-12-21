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
                guard !still, RootView.forcedInsets == nil else { return }
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { on = true }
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
            guard !still, RootView.forcedInsets == nil else { phase = true; return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { phase = true }
        }
    }
}

/// One reward on a wooden slot: big icon, outlined amount at the bottom. `next` glows gold and
/// runs a shine, `done` greys out under a tick.
struct RewardTile: View {
    enum Look { case plain, next, done }
    let reward: OrderReward
    var size: CGFloat = 52
    var look: Look = .plain
    var beat = 0
    /// Show «×1» for chests, packs and the rainbow too (they have no amount of their own).
    var countOne = false

    var body: some View {
        ZStack {
            Sprite(look == .next ? "tile_glow" : "tile_slot").frame(width: size, height: size)
            Sprite(OrderCard.icon(reward)).frame(width: size * 0.68, height: size * 0.68)
                .offset(y: -size * 0.04)
                .saturation(look == .done ? 0.2 : 1).opacity(look == .done ? 0.55 : 1)
            if let n = OrderCard.amount(reward) ?? (countOne ? 1 : nil) {
                Outlined(text: OrderCard.amount(reward) == nil ? "×\(n)" : "\(n)", size: max(11, size * 0.26))
                    .offset(x: size * 0.18, y: size * 0.3)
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
