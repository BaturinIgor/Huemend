import SwiftUI
import HueCore

/// «Зимние огни»: the winter valley at dusk, the tree whose garland lights up step by step,
/// 10 reward steps, the holiday pass. Art: Igor's ev_winter_* set.
struct WinterPopup: View {
    @ObservedObject var store: GameStore
    @ObservedObject var clock: TickClock
    let width: CGFloat

    var body: some View {
        let g = store.game, s = store.state
        let left = max(0, Int((g.winterEnds ?? .distantPast).timeIntervalSinceNow))
        let top = Winter.steps.last ?? 1
        let progress = min(1, Double(s.winterLights) / Double(top))
        PopupCard(title: L10n.t("winter.title"), width: width, close: { store.overlay = nil }) {
            ZStack(alignment: .bottom) {
                if let img = Art.ui("ev_winter_banner") {
                    Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                        .frame(width: width - 32, height: PopupHost.compact ? 104 : 150).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityHidden(true)
                }
                HStack(alignment: .bottom, spacing: 4) {
                    Sprite("plum_skin_winter").frame(width: PopupHost.compact ? 56 : 70, height: PopupHost.compact ? 56 : 70)
                    Spacer(minLength: 0)
                    // the tree lights up as the garland fills: grey and dim at the start, full colour at the top
                    Sprite("ev_winter_tree").frame(width: PopupHost.compact ? 72 : 92, height: PopupHost.compact ? 84 : 108)
                        .saturation(0.3 + 0.7 * progress)
                        .brightness(-0.15 * (1 - progress))
                        .shadow(color: Color.yellow.opacity(0.6 * progress), radius: 10 * progress)
                }
                .padding(.horizontal, 10)
            }
            .frame(width: width - 32, height: PopupHost.compact ? 104 : 150)
            Text(L10n.t("winter.desc"))
                .font(Theme.font(PopupHost.compact ? 12 : 13)).foregroundColor(Theme.ink)
                .multilineTextAlignment(.center).lineLimit(4).minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
            Text(L10n.t("winter.orders", Winter.orderLights))
                .font(Theme.font(12)).foregroundColor(Theme.ink.opacity(0.75))
                .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: 10) {
                HStack(spacing: 3) {
                    Sprite("ev_snow").frame(width: 20, height: 20)
                    Outlined(text: "\(s.winterLights)", size: 15)
                }
                HStack(spacing: 3) {
                    Sprite("ic_hourglass").frame(width: 18, height: 18)
                    Outlined(text: left >= 86400 ? L10n.t("winter.days", left / 86400)
                                                 : String(format: "%d:%02d:%02d", left / 3600, left / 60 % 60, left % 60), size: 14)
                }
                .id(clock.second)
            }
            .environment(\.layoutDirection, .leftToRight)
            let steps = VStack(spacing: 5) {
                ForEach(Array(Winter.steps.enumerated()), id: \.offset) { i, need in
                    if RootView.forcedInsets == nil || i < 5 {
                        WinterStepRow(i: i, need: need, lights: s.winterLights, paid: i < s.winterPaid)
                    }
                }
                // after the top: the next bonus step, so there is always something to light
                if s.winterPaid >= Winter.steps.count, RootView.forcedInsets == nil {
                    WinterStepRow(i: Winter.steps.count + s.winterTail, need: Winter.tailNeed(s.winterTail),
                                  lights: s.winterLights, paid: false)
                }
            }
            // CI renders draw ScrollView content blank: show the first rows flat there.
            if RootView.forcedInsets != nil { steps } else {
                ScrollView(.vertical, showsIndicators: false) { steps }.frame(maxHeight: 300)
            }
            // no pass sale in the last 48 h or when almost everything is already lit
            if !s.winterPass, (store.game.winterEnds?.timeIntervalSinceNow ?? 0) > 48 * 3600, s.winterPaid < Winter.steps.count - 1 {
                VStack(spacing: 3) {
                    Text(L10n.t("winter.pass.desc", Winter.passBonusLights))
                        .font(Theme.font(12)).foregroundColor(Theme.ink)
                        .multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 10)
                    HStack(spacing: 6) {
                        Sprite("ev_winter_flag").frame(width: 30, height: 30)
                        Outlined(text: L10n.t("winter.pass"), size: 14)
                        PriceButton(id: Winter.passProduct, size: 14, skin: "btn_purple")
                    }
                }
                .padding(.vertical, 8).padding(.horizontal, 6)
                .frame(maxWidth: width - 40)
                .background(Stretch("panel_paper", corner: 0.25))
            } else {
                HStack(spacing: 4) {
                    Sprite("ev_winter_flag").frame(width: 24, height: 24)
                    Outlined(text: L10n.t("winter.pass.on"), size: 13)
                }
            }
        }
    }
}

private struct WinterStepRow: View {
    let i: Int
    let need: Int
    let lights: Int
    let paid: Bool

    var body: some View {
        // r11: mirrored in Arabic (the row follows the reading direction, numbers stay LTR),
        // rewards on wooden slots like every other reward list
        HStack(spacing: 6) {
            Outlined(text: "\(i + 1)", size: 13).frame(width: 18)
            FillBar(id: "winter.\(i)", value: Double(lights) / Double(max(1, need)), width: 64, height: 12,
                    skin: paid ? "bar_gold" : "bar_green")
            Outlined(text: L10n.num(need, shortFrom: 10_000), size: 11).frame(width: 40, alignment: .leading)
                .environment(\.layoutDirection, .leftToRight)
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                if Winter.stoveUpgradeSteps.contains(i) {
                    RewardTile(icon: "gen_cocoa_\(i == 3 ? 1 : 2)", text: nil, size: 30, look: paid ? .done : .plain)
                }
                ForEach(Array(Winter.rewards(step: i).enumerated()), id: \.offset) { _, r in
                    RewardTile(reward: r, size: 30, look: paid ? .done : .plain, countOne: true)
                }
                if i == Winter.steps.count - 1 { RewardTile(icon: "plum_skin_winter", text: nil, size: 30, look: paid ? .done : .plain) }
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(Stretch("panel_paper", corner: 0.25).opacity(paid ? 0.6 : 1))
    }
}
