import SwiftUI
import HueCore

/// Generator boost toggle ×1/×2/×4/×8 (Igor, Dec 20): shown once ×2 is unlocked.
struct BoostButton: View {
    @ObservedObject var store: GameStore

    var body: some View {
        let b = store.state.spawnBoost
        Button { store.cycleBoost() } label: {
            HStack(spacing: 1) {
                Sprite("icon_boost").frame(width: 22, height: 24)
                Outlined(text: "×\(b)", size: 14, color: b > 1 ? Theme.gold : .white)
            }
            .frame(width: 52, height: 30)
            .background(Stretch(b > 1 ? "btn_purple" : "btn_round_ring", corner: 0.4))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(L10n.t("boost.hint"))
    }
}

/// Energy marathon button: spent / next step, the time left under it.
struct MarathonButton: View {
    @ObservedObject var store: GameStore
    @State private var bounce: CGFloat = 1

    var body: some View {
        let g = store.game
        let steps = g.balance.marathonSteps
        let next = g.marathonNext.map { steps[$0] }
        Button { Sound.play(.click); store.present(.marathon) } label: {
            Sprite("chest_energy_1").frame(width: 28, height: 28)
                .frame(width: 36, height: 36)
                .background(Stretch("btn_round_ring"))
                .overlay(alignment: .bottom) {
                    if let next {
                        Outlined(text: "\(min(store.state.marathonSpent, next))/\(next)", size: 12).offset(y: 6)
                    }
                }
        }
        .buttonStyle(Squish())
        .scaleEffect(bounce)
        .onChange(of: store.hudBump["marathon"] ?? 0) { _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { bounce = 1.35 }
            DispatchQueue.main.async { withAnimation(.spring(response: 0.35, dampingFraction: 0.35)) { bounce = 1 } }
        }
        .accessibilityLabel(L10n.t("marathon.title"))
    }
}

struct MarathonPopup: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    let width: CGFloat

    var body: some View {
        let g = store.game
        let s = store.state
        let steps = g.balance.marathonSteps
        let left = max(0, Int((s.marathonEnds ?? .distantPast).timeIntervalSinceNow))
        PopupCard(title: L10n.t("marathon.title"), width: width, close: { store.overlay = nil }) {
            Text(L10n.t("marathon.desc"))
                .font(Theme.font(14)).foregroundColor(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7)
            HStack(spacing: 4) {
                Sprite("ic_hourglass").frame(width: 18, height: 18)
                Outlined(text: String(format: "%d:%02d:%02d", left / 3600, left / 60 % 60, left % 60), size: 15)
            }
            .environment(\.layoutDirection, .leftToRight)
            .id(clock.second)
            VStack(spacing: 6) {
                ForEach(Array(steps.enumerated()), id: \.offset) { i, need in
                    let paid = i < s.marathonPaid
                    HStack(spacing: 8) {
                        HStack(spacing: 2) {
                            Sprite("ic_energy").frame(width: 18, height: 18)
                            Outlined(text: L10n.num(need, shortFrom: 10_000), size: 14)
                        }
                        .environment(\.layoutDirection, .leftToRight)
                        .frame(width: 62, alignment: .leading)
                        FillBar(id: "marathon.\(i)", value: Double(s.marathonSpent) / Double(max(1, need)), width: 72, height: 14,
                                skin: paid ? "bar_gold" : "bar_green")
                        Spacer(minLength: 0)
                        HStack(spacing: 3) {
                            ForEach(Array(Game.marathonRewards(step: i).enumerated()), id: \.offset) { _, r in
                                RewardTile(reward: r, size: 34, look: paid ? .done : .plain, countOne: true)
                            }
                        }
                        .environment(\.layoutDirection, .leftToRight)
                    }
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Stretch("panel_paper", corner: 0.25).opacity(paid ? 0.6 : 1))
                }
            }
        }
    }
}

/// «Тропинка подарков» (sandwich ladder): 8 steps, free and paid alternate, taken in order.
struct LadderPopup: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    let width: CGFloat

    var body: some View {
        let s = store.state
        let left = Int(store.game.ladderSecondsLeft)
        let col = (width - 32 - 18) / 4
        PopupCard(title: L10n.t("ladder.title"), width: width, close: { store.overlay = nil }) {
            Sprite("ladder_header")
                .aspectRatio(2.3, contentMode: .fit)
                .frame(maxWidth: width - 40, maxHeight: 110)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(L10n.t("ladder.desc"))
                .font(Theme.font(14)).foregroundColor(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7)
            HStack(spacing: 4) {
                Sprite("ic_hourglass").frame(width: 18, height: 18)
                Outlined(text: String(format: "%d:%02d:%02d", left / 3600, left / 60 % 60, left % 60), size: 15)
            }
            .environment(\.layoutDirection, .leftToRight)
            .id(clock.second)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(col), spacing: 6), count: 4), spacing: 6) {
                ForEach(0..<Game.ladderSteps, id: \.self) { i in
                    step(i, current: s.ladderStep, width: col)
                        .environment(\.layoutDirection, .leftToRight)
                }
            }
            // r11 RTL: the path runs from the right in Arabic, like the calendar
        }
    }

    private func step(_ i: Int, current: Int, width: CGFloat) -> some View {
        let done = i < current
        let paid = Game.ladderPaid[i]
        return VStack(spacing: 2) {
            let rs = Game.ladderRewards(step: i)
            let tile = floor(min(36, (width - 8 - 2) / 2))
            // up to 4 prizes: a 2 × 2 block of wooden slots
            VStack(spacing: 2) {
                ForEach(0..<(rs.count + 1) / 2, id: \.self) { row in
                    HStack(spacing: 2) {
                        ForEach(rs[(row * 2)..<min(rs.count, row * 2 + 2)], id: \.self) { r in
                            RewardTile(reward: r, size: tile, look: done ? .done : .plain, countOne: true)
                        }
                    }
                }
            }
            .frame(height: tile * 2 + 2)
            Group {
                if done {
                    Sprite("badge_check").frame(width: 26, height: 26)
                } else if i == current {
                    if let id = paid {
                        PriceButton(id: id, size: 12, skin: "btn_purple")
                    } else {
                        ArtButton(title: L10n.t("ladder.free"), skin: "btn_green", size: 12) { store.claimLadder() }
                    }
                } else if let id = paid {
                    // r11: a locked paid step says what it will cost
                    HStack(spacing: 2) {
                        Sprite("ic_lock").frame(width: 14, height: 14).opacity(0.6)
                        Text(Purchases.shared.price(id)).font(Theme.num(12)).foregroundColor(Theme.ink.opacity(0.75))
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                } else {
                    Sprite("ic_lock").frame(width: 22, height: 22).opacity(0.6)
                }
            }
            .frame(width: width - 6, height: 34)
        }
        .frame(width: width)
        .padding(.vertical, 4)
        .background(Stretch("panel_paper", corner: 0.25).opacity(done ? 0.55 : 1)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.gold, lineWidth: i == current ? 3 : 0)))
    }
}

/// Daily gift calendar: 7 days in a row, the 7th is the big one; a missed day never resets it.
struct CalendarPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat

    var body: some View {
        let ready = store.game.calendarReady
        let current = store.game.calendarIndex
        let col = (width - 32 - 18) / 4
        PopupCard(title: L10n.t("cal.title"), width: width, close: { store.overlay = nil }) {
            Text(L10n.t("cal.desc"))
                .font(Theme.font(14)).foregroundColor(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.75)
            // r11: every gift on a wooden slot; day 7 is a double card so its 4 prizes sit in one row
            // (they used to be stacked in a column and ran out of the card)
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(0..<4, id: \.self) { i in day(i, current: current, ready: ready, width: col) }
                }
                HStack(spacing: 6) {
                    ForEach(4..<Game.calendarDays - 1, id: \.self) { i in day(i, current: current, ready: ready, width: col) }
                    day(Game.calendarDays - 1, current: current, ready: ready, width: col * 2 + 6)
                }
            }
            if ready {
                ArtButton(title: L10n.t("cal.claim"), skin: "btn_green", size: 18) {
                    store.claimCalendar()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { store.overlay = nil }
                }
            } else {
                Text(L10n.t("cal.tomorrow"))
                    .font(Theme.font(14)).foregroundColor(Theme.ink.opacity(0.75))
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            }
        }
    }

    private func day(_ i: Int, current: Int, ready: Bool, width: CGFloat) -> some View {
        let done = i < current
        let today = i == current && ready
        let big = i == Game.calendarDays - 1
        let rs = Game.calendarRewards(day: i)
        // tiles shrink with the count so every prize stays inside its card
        let tile = min(big ? 44 : 46, floor((width - 10 - CGFloat(rs.count - 1) * 3) / CGFloat(max(1, rs.count))))
        return VStack(spacing: 3) {
            Outlined(text: L10n.t("cal.day", i + 1), size: 12, color: big ? Theme.gold : .white, minScale: 0.7)
                .frame(maxWidth: width - 8)
            HStack(spacing: 3) {
                ForEach(Array(rs.enumerated()), id: \.offset) { _, r in
                    RewardTile(reward: r, size: tile, look: done ? .done : (today ? .next : .plain), beat: store.idleBeat, countOne: true)
                }
            }
            .frame(height: 48)
            .environment(\.layoutDirection, .leftToRight)
        }
        .frame(width: width)
        .padding(.vertical, 6)
        .background(Stretch(big ? "panel" : "panel_paper", corner: 0.25).opacity(done ? 0.5 : 1)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.gold, lineWidth: today ? 3 : 0)))
        .scaleEffect(today ? 1.04 : 1)
    }
}
