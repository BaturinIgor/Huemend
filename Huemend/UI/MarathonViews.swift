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
                            Outlined(text: "\(need)", size: 14)
                        }
                        .frame(width: 70, alignment: .leading)
                        ZStack(alignment: .leading) {
                            Stretch("bar_empty", corner: 0.45)
                            Stretch(paid ? "bar_gold" : "bar_green", corner: 0.45)
                                .frame(width: max(12, 80 * CGFloat(min(1, Double(s.marathonSpent) / Double(need)))))
                        }
                        .frame(width: 80, height: 14)
                        Spacer(minLength: 0)
                        HStack(spacing: 3) {
                            ForEach(Array(Game.marathonRewards(step: i).enumerated()), id: \.offset) { _, r in
                                HStack(spacing: 0) {
                                    Sprite(OrderCard.icon(r)).frame(width: 26, height: 26)
                                    if let n = OrderCard.amount(r) { Outlined(text: "\(n)", size: 12) }
                                }
                            }
                        }
                        if paid { Sprite("badge_check").frame(width: 22, height: 22) }
                    }
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background(Stretch("panel_paper", corner: 0.25).opacity(paid ? 0.6 : 1))
                    .environment(\.layoutDirection, .leftToRight)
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
                }
            }
            .environment(\.layoutDirection, .leftToRight)
        }
    }

    private func step(_ i: Int, current: Int, width: CGFloat) -> some View {
        let done = i < current
        let paid = Game.ladderPaid[i]
        return VStack(spacing: 2) {
            VStack(spacing: 0) {
                ForEach(Array(Game.ladderRewards(step: i).enumerated()), id: \.offset) { _, r in
                    HStack(spacing: 1) {
                        Sprite(OrderCard.icon(r)).frame(width: 22, height: 22)
                        if let n = OrderCard.amount(r) { Outlined(text: "\(n)", size: 12) }
                    }
                }
            }
            .frame(height: 70)
            Group {
                if done {
                    Sprite("badge_check").frame(width: 26, height: 26)
                } else if i == current {
                    if let id = paid {
                        PriceButton(id: id, size: 12, skin: "btn_purple")
                    } else {
                        ArtButton(title: L10n.t("ladder.free"), skin: "btn_green", size: 12) { store.claimLadder() }
                    }
                } else {
                    Sprite("ic_lock").frame(width: 22, height: 22).opacity(0.6)
                }
            }
            .frame(height: 34)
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
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(col), spacing: 6), count: 4), spacing: 6) {
                ForEach(0..<Game.calendarDays, id: \.self) { i in
                    day(i, current: current, ready: ready, width: col)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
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
        return VStack(spacing: 2) {
            Outlined(text: L10n.t("cal.day", i + 1), size: 12, color: big ? Theme.gold : .white)
            let rs = Game.calendarRewards(day: i)
            // icons shrink with the count so day 7 (3 prizes) stays inside its card
            let ic = min(big ? 26 : 22, 70 / CGFloat(max(1, rs.count)))
            VStack(spacing: 0) {
                ForEach(Array(rs.enumerated()), id: \.offset) { _, r in
                    HStack(spacing: 1) {
                        Sprite(OrderCard.icon(r)).frame(width: ic, height: ic)
                        if let n = OrderCard.amount(r) { Outlined(text: "\(n)", size: 12) }
                    }
                }
            }
            .frame(height: 76)
            .overlay(alignment: .topTrailing) {
                if done { Sprite("badge_check").frame(width: 24, height: 24) }
            }
        }
        .frame(width: width)
        .padding(.vertical, 4)
        .background(Stretch(big ? "panel" : "panel_paper", corner: 0.25).opacity(done ? 0.5 : 1)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.gold, lineWidth: today ? 3 : 0)))
        .scaleEffect(today ? 1.04 : 1)
    }
}
