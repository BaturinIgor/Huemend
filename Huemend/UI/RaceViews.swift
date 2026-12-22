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
        L10n.duration(end.timeIntervalSinceNow)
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
                    if let next { Outlined(text: "\(Int(next.progress * 100))%", size: 12).offset(y: 6) }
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
                // round 14: the golden hour (12:00 and 20:00 local) is announced ahead
                if r != nil {
                    let on = store.game.isGoldenHour
                    let left: TimeInterval = on ? store.game.goldenLeft : store.game.goldenIn
                    Text(L10n.t(on ? "race.golden.now" : "race.golden.soon", L10n.duration(left)))
                        .font(Theme.font(12)).foregroundColor(on ? Theme.gold : Theme.ink.opacity(0.75))
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                // round 12 (genre fan, three rounds in a row): villagers race next to the player
                if r != nil {
                    let rivals = store.game.raceRivals
                    let place = store.game.racePlace
                    let line: [(String?, Int)] = (rivals.map { (Optional($0.villager), $0.points) } + [(nil, points)])
                        .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0 == nil }   // a tie goes to the player, like the place line
                    HStack(spacing: 4) {
                        ForEach(Array(line.enumerated()), id: \.offset) { n, e in
                            VStack(spacing: 1) {
                                Group {
                                    if let v = e.0 { Sprite("vil_\(v)_master") } else { Sprite("race_plum") }   // whole figure, never cropped
                                }
                                .frame(width: PopupHost.compact ? 36 : 42, height: PopupHost.compact ? 40 : 48)
                                Outlined(text: "\(n + 1). " + L10n.num(e.1, shortFrom: 10_000), size: 11, color: e.0 == nil ? Theme.gold : .white)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .frame(width: (inner - 16) / 5)
                            .padding(.vertical, 3)
                            .background(Stretch("tile_glow", corner: 0.3).opacity(e.0 == nil ? 0.9 : 0))
                        }
                    }
                    .padding(.horizontal, 4).padding(.vertical, 2)
                    .background(Stretch("panel_dark", corner: 0.25).opacity(0.85))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(L10n.t("race.place", place))
                    Text(L10n.t("race.place", place))
                        .font(Theme.font(13)).foregroundColor(Theme.ink)
                }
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
                            // r11: fills from the value seen last time; from the right in Arabic
                            FillBar(id: "race.\(r?.index ?? 0).\(i)", value: frac, width: inner - 110, height: 16,
                                    skin: done ? "bar_gold" : "bar_green",
                                    label: done ? L10n.num(to, shortFrom: 100_000) : "\(L10n.num(min(points, to), shortFrom: 100_000))/\(L10n.num(to, shortFrom: 100_000))")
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
        var items: [RewardBurst.Item] = []
        if r.energy > 0 { items.append(.init(icon: "ic_energy", text: "+\(r.energy)")) }
        if r.coins > 0 { items.append(.init(icon: "ic_coin", text: "+\(L10n.num(r.coins, shortFrom: 10_000))")) }
        if r.gems > 0 { items.append(.init(icon: "ic_gem", text: "+\(r.gems)")) }
        if r.giftTier != nil { items.append(.init(icon: "gift_\(min(3, r.giftTier ?? 0))", text: "×1")) }
        for c in r.chests {
            if case .chest(let k, let t) = c { items.append(.init(icon: "chest_\(k.rawValue)_\(t)", text: "×1")) }
            else if case .rainbow = c { items.append(.init(icon: "rainbow_drop", text: "×1")) }
        }
        if let skin = r.skin { items.append(.init(icon: "plum_skin_\(skin)", text: nil)) }
        let chest: CGFloat = PopupHost.compact ? 96 : 124
        return PopupCard(title: L10n.t("race.chest"), width: width, close: { close(r) }) {
            VStack(spacing: 8) {
                Text(L10n.t("race.c\(i)")).font(Theme.font(16)).foregroundColor(Theme.ink)
                // r11: the chest opens on turning rays with a paint splash, the prizes hop in one by one
                ZStack {
                    PrizeRays(size: chest * 1.9)
                    HaloGlow(size: chest * 1.25)
                    BurstPop(trigger: shown ? 1 : 0, size: chest * 1.5)
                    Sprite("race_chest_\(i)_open")
                        .frame(width: chest, height: chest)
                        .scaleEffect(shown ? 1 : 0.3)
                        .rotationEffect(.degrees(shown ? 0 : -12))
                        .animation(.spring(response: 0.45, dampingFraction: 0.5), value: shown)
                }
                .frame(width: width - 40, height: chest * 1.15)
                .clipped()
                RewardBurst(items: items, tile: PopupHost.compact ? 52 : 60)
                ArtButton(title: L10n.t("btn.great"), skin: "btn_green", size: 18) { close(r) }
            }
            .onAppear { shown = true }
        }
    }

    /// The prizes fly from the card to the counters when it closes.
    private func close(_ r: RaceReward) {
        store.overlay = nil
        store.flyToHUD(energy: r.energy > 0, coins: r.coins > 0, gems: r.gems > 0)
    }
}
