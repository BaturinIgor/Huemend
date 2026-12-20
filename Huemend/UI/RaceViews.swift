//
//  RaceViews.swift
//  Paint Race: the HUD button, the race card (4 chests on the way) and the opened-chest popup.
//

import SwiftUI
import HueCore

/// Steps of the race that carry a chest (copper, silver, gold, diamond).
enum RaceUI {
    static let chestSteps = [2, 5, 8, 11]

    static func timeLeft(_ end: Date) -> String {
        let s = max(0, Int(end.timeIntervalSinceNow))
        return String(format: "%d:%02d", s / 3600, (s % 3600) / 60)
    }
}

/// HUD button: the next chest, how far to it, and a bounce whenever points arrive.
struct RaceButton: View {
    @ObservedObject var store: GameStore
    @State private var bounce: CGFloat = 1

    var body: some View {
        let next = store.game.raceNextChest
        Button { Sound.play(.click); store.present(.race) } label: {
            Sprite(next.map { "race_chest_\($0.chest.rawValue)" } ?? "race_chest_3_open")
                .frame(width: 30, height: 30)
                .frame(width: 36, height: 36)
                .background(Stretch("btn_round_ring"))
                .overlay(alignment: .bottom) {
                    if let next { Outlined(text: "\(Int(next.progress * 100))%", size: 10).offset(y: 6) }
                }
        }
        .buttonStyle(Squish())
        .scaleEffect(bounce)
        .onChange(of: store.hudBump["race"] ?? 0) { _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { bounce = 1.35 }
            DispatchQueue.main.async { withAnimation(.spring(response: 0.35, dampingFraction: 0.35)) { bounce = 1 } }
        }
        .hudAnchor("race")
        .accessibilityLabel(L10n.t("race.title"))
    }
}

struct RacePopup: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    let width: CGFloat

    var body: some View {
        let r = store.state.race
        let points = r?.points ?? 0
        let given = r?.stepsGiven ?? 0
        let inner = width - 48
        PopupCard(title: L10n.t("race.title"), width: width, close: { store.overlay = nil }) {
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    Sprite("race_plum").frame(width: PopupHost.compact ? 48 : 58, height: PopupHost.compact ? 48 : 58)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.t("race.desc"))
                            .font(Theme.font(13)).foregroundColor(Theme.ink)
                            .lineLimit(3).minimumScaleFactor(0.7)
                        if let r {
                            HStack(spacing: 4) {
                                Sprite("ic_timer").frame(width: 18, height: 18)
                                Outlined(text: (clock.second >= 0 ? "" : "") + RaceUI.timeLeft(r.endsAt), size: 14)
                            }
                            .environment(\.layoutDirection, .leftToRight)
                        }
                    }
                    Spacer(minLength: 0)
                }
                Outlined(text: L10n.t("race.points", points), size: 18, color: Theme.gold)
                ForEach(Array(RaceUI.chestSteps.enumerated()), id: \.offset) { i, step in
                    let done = given > step
                    let from = step >= 3 ? Race.thresholds[step - 3] : 0
                    let to = Race.thresholds[step]
                    let frac = done ? 1 : max(0, min(1, Double(points - from) / Double(to - from)))
                    let current = !done && (i == 0 || given > RaceUI.chestSteps[i - 1])
                    HStack(spacing: 8) {
                        Sprite(done ? "race_chest_\(i)_open" : "race_chest_\(i)")
                            .frame(width: PopupHost.compact ? 36 : 44, height: PopupHost.compact ? 36 : 44)
                            .scaleEffect(current && store.idleBeat % 2 == 0 ? 1.08 : 1)
                            .animation(.spring(response: 0.35, dampingFraction: 0.4), value: store.idleBeat)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.t("race.c\(i)")).font(Theme.font(14)).foregroundColor(Theme.ink)
                                .lineLimit(1).minimumScaleFactor(0.7)
                            ZStack(alignment: .leading) {
                                Stretch("bar_empty", corner: 0.45)
                                Stretch(done ? "bar_gold" : "bar_green", corner: 0.45)
                                    .frame(width: max(14, (inner - 110) * CGFloat(frac)))
                                    .opacity(frac > 0.01 ? 1 : 0)
                                Outlined(text: done ? "\(to)" : "\(min(points, to))/\(to)", size: 11)
                                    .frame(maxWidth: .infinity)
                            }
                            .frame(width: inner - 110, height: 16)
                            .environment(\.layoutDirection, .leftToRight)
                        }
                        Spacer(minLength: 0)
                        if done { Sprite("badge_check").frame(width: 24, height: 24) }
                    }
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .background(Stretch("panel_paper", corner: 0.25))
                    .opacity(done || current ? 1 : 0.75)
                }
                if let next = store.game.raceNext {
                    Text(L10n.t("race.need", next.need))
                        .font(Theme.font(13)).foregroundColor(Theme.ink.opacity(0.8))
                } else if r != nil {
                    Outlined(text: L10n.t("race.done"), size: 16, color: Theme.gold)
                }
            }
        }
    }
}

/// Opened race chest: the chest pops in, the rewards hop in one by one.
struct RaceChestPopup: View {
    @ObservedObject var store: GameStore
    let step: Int
    let width: CGFloat
    @State private var shown = false

    var body: some View {
        let i = Race.chest(atStep: step)?.rawValue ?? 0
        let r = Race.reward(step: step)
        var items: [(String, String)] = []
        if r.energy > 0 { items.append(("ic_energy", "+\(r.energy)")) }
        if r.coins > 0 { items.append(("ic_coin", "+\(L10n.num(r.coins))")) }
        if r.gems > 0 { items.append(("ic_gem", "+\(r.gems)")) }
        if r.giftTier != nil { items.append(("gift_\(min(3, r.giftTier ?? 0))", "×1")) }
        for c in r.chests { if case .chest(let k, let t) = c { items.append(("chest_\(k.rawValue)_\(t)", "×1")) } else if case .rainbow = c { items.append(("rainbow_drop", "×1")) } }
        if let skin = r.skin { items.append(("plum_skin_\(skin)", "")) }
        return PopupCard(title: L10n.t("race.chest"), width: width, close: { store.overlay = nil }) {
            VStack(spacing: 8) {
                Text(L10n.t("race.c\(i)")).font(Theme.font(16)).foregroundColor(Theme.ink)
                Sprite("race_chest_\(i)_open")
                    .frame(width: PopupHost.compact ? 88 : 112, height: PopupHost.compact ? 88 : 112)
                    .scaleEffect(shown ? 1 : 0.3)
                    .rotationEffect(.degrees(shown ? 0 : -12))
                    .animation(.spring(response: 0.45, dampingFraction: 0.5), value: shown)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(64), spacing: 6), count: min(4, max(1, items.count))), spacing: 6) {
                    ForEach(Array(items.enumerated()), id: \.offset) { n, it in
                        VStack(spacing: 2) {
                            Sprite(it.0).frame(width: 36, height: 36)
                            if !it.1.isEmpty { Outlined(text: it.1, size: 13) }
                        }
                        .frame(width: 64, height: 58)
                        .background(Stretch("panel_paper", corner: 0.25))
                        .scaleEffect(shown ? 1 : 0.2)
                        .opacity(shown ? 1 : 0)
                        .animation(.spring(response: 0.4, dampingFraction: 0.55).delay(0.25 + Double(n) * 0.08), value: shown)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                ArtButton(title: L10n.t("btn.great"), skin: "btn_green", size: 18) { store.overlay = nil }
            }
            .onAppear { shown = true }
        }
    }
}
