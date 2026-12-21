import SwiftUI
import UIKit
import HueCore

/// Area map of one painting: label per pixel (512×512, 0 = always coloured) + areas with their paint.
final class PaintData {
    struct Region: Decodable { let c: Int; let x: Int; let y: Int; let r: Double }
    static let side = 512
    private static var cache: [Int: PaintData] = [:]
    let regions: [Region]
    let labels: [UInt8]

    init?(_ n: Int) {
        guard let jp = Bundle.main.path(forResource: "painting_\(n)", ofType: "json"),
              let lp = Bundle.main.path(forResource: "painting_\(n)", ofType: "lbl"),
              let jd = FileManager.default.contents(atPath: jp),
              let ld = FileManager.default.contents(atPath: lp),
              let r = try? JSONDecoder().decode([Region].self, from: jd),
              ld.count == Self.side * Self.side else { return nil }
        regions = r
        labels = [UInt8](ld)
    }

    static func load(_ n: Int) -> PaintData? {
        if let d = cache[n] { return d }
        let d = PaintData(n)
        cache[n] = d
        return d
    }

    func label(atX x: CGFloat, y: CGFloat) -> Int {
        let s = Self.side
        let ix = min(s - 1, max(0, Int(x * CGFloat(s)))), iy = min(s - 1, max(0, Int(y * CGFloat(s))))
        return Int(labels[iy * s + ix])
    }

    private var memoKey: [Int]?
    private var memo: UIImage?
    /// Same as mask(filled:), remembered for the last set (the view asks on every redraw).
    func cachedMask(filled: [Int]) -> UIImage? {
        if memoKey == filled, let m = memo { return m }
        memo = mask(filled: filled)
        memoKey = filled
        return memo
    }

    /// White where the coloured painting shows (always-coloured bits + filled areas).
    func mask(filled: [Int]) -> UIImage? {
        var on = [Bool](repeating: false, count: 256)
        on[0] = true
        for f in filled where f < 256 { on[f] = true }
        let px = labels.map { on[Int($0)] ? UInt8(255) : 0 }
        guard let provider = CGDataProvider(data: Data(px) as CFData),
              let cg = CGImage(width: Self.side, height: Self.side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: Self.side,
                               space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0),
                               provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

/// The six paints, in jar order.
enum PaintColors {
    static let all: [Color] = [
        Color(red: 0.86, green: 0.16, blue: 0.16), Color(red: 0.94, green: 0.55, blue: 0.12), Color(red: 0.96, green: 0.82, blue: 0.2),
        Color(red: 0.31, green: 0.67, blue: 0.24), Color(red: 0.2, green: 0.47, blue: 0.86), Color(red: 0.55, green: 0.27, blue: 0.75),
    ]
}

/// «Мастерская красок»: pick a paint, tap the areas with its number. Each fill uses one paint.
struct StudioPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @State private var color = 1
    @State private var pulse = false
    @State private var wrong: CGPoint?

    var body: some View {
        let g = store.game, s = store.state
        let side = min(width - 32, PopupHost.compact ? 300 : 360)
        PopupCard(title: L10n.t("studio.title"), width: width, close: { store.overlay = nil }) {
            if g.studioAllDone {
                Text(L10n.t("studio.alldone")).font(Theme.font(14)).foregroundColor(Theme.ink).multilineTextAlignment(.center)
                ArtButton(title: L10n.t("gallery.title"), skin: "btn_green", size: 16, enabled: true) { store.present(.gallery) }
            } else if let data = PaintData.load(s.paintIndex) {
                canvas(data, side: side)
                HStack {
                    Text(L10n.t("studio.progress", s.paintFilled.count, data.regions.count))
                        .font(Theme.font(12)).foregroundColor(Theme.ink)
                    Spacer()
                    HStack(spacing: 2) {
                        Sprite("ic_gem").frame(width: 16, height: 16)
                        Text("+\(Studio.doneGems)").font(Theme.num(13)).foregroundColor(Theme.ink)
                    }
                }
                .frame(width: side)
                jars(data)
                if !s.paintingsDone.isEmpty {
                    Button { store.present(.gallery) } label: {
                        Text(L10n.t("gallery.title")).font(Theme.font(13)).foregroundColor(Theme.ink).underline()
                    }
                }
            }
        }
        .onAppear { withAnimation(.easeInOut(duration: 0.8).repeatForever()) { pulse = true } }
    }

    private func canvas(_ data: PaintData, side: CGFloat) -> some View {
        let s = store.state
        let filled = s.paintFilled
        let maskImg = data.cachedMask(filled: filled)
        let left = Set(1...max(1, data.regions.count)).subtracting(filled)
        return ZStack(alignment: .topLeading) {
            if let line = Art.ui("painting_\(s.paintIndex)_line") {
                Image(uiImage: line).resizable().frame(width: side, height: side)
            }
            if let col = Art.ui("painting_\(s.paintIndex)"), let m = maskImg {
                Image(uiImage: col).resizable().frame(width: side, height: side)
                    .mask(Image(uiImage: m).resizable().frame(width: side, height: side).luminanceToAlpha())
            }
            // numbers on the areas still to paint with the chosen colour
            ForEach(Array(data.regions.enumerated()).filter { left.contains($0.offset + 1) && $0.element.c == color && $0.element.r >= 6 }, id: \.offset) { _, r in
                Text("\(r.c + 1)")
                    .font(Theme.num(11)).foregroundColor(.white)
                    .frame(width: 18, height: 18)
                    .background(Circle().fill(PaintColors.all[r.c]))
                    .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                    .scaleEffect(pulse ? 1.12 : 0.92)
                    .position(x: CGFloat(r.x) / CGFloat(PaintData.side) * side, y: CGFloat(r.y) / CGFloat(PaintData.side) * side)
                    .allowsHitTesting(false)
            }
            if let w = wrong {
                Image(systemName: "xmark.circle.fill").font(.system(size: 22, weight: .black)).foregroundColor(.red)
                    .position(w).transition(.opacity)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.ink.opacity(0.4), lineWidth: 2))
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onEnded { v in
            tap(data, at: v.location, side: side)
        })
        .accessibilityLabel(L10n.t("studio.title"))
    }

    private func tap(_ data: PaintData, at p: CGPoint, side: CGFloat) {
        let id = data.label(atX: p.x / side, y: p.y / side)
        guard id > 0, data.regions.indices.contains(id - 1), !store.state.paintFilled.contains(id) else { return }
        let r = data.regions[id - 1]
        if r.c != color {
            // the area wants another paint: switch to it so the next tap works
            Sound.play(.fail)
            withAnimation { wrong = p; color = r.c }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { withAnimation { wrong = nil } }
            return
        }
        store.fillRegion(id, color: r.c, total: data.regions.count)
    }

    private func jars(_ data: PaintData) -> some View {
        let s = store.state
        let leftByColor = Dictionary(grouping: data.regions.enumerated().filter { !s.paintFilled.contains($0.offset + 1) }, by: { $0.element.c })
        return HStack(spacing: 4) {
            ForEach(0..<Studio.colors, id: \.self) { c in
                let need = leftByColor[c]?.count ?? 0
                VStack(spacing: 1) {
                    Button { Sound.play(.click); color = c } label: {
                        ZStack(alignment: .bottomTrailing) {
                            Sprite("paint_jar_\(c)").frame(width: 42, height: 42)
                                .opacity(need == 0 ? 0.4 : 1)
                            Text("\(store.game.paintFills(c))").font(Theme.num(11)).foregroundColor(.white)
                                .padding(.horizontal, 4).background(Capsule().fill(Color.black.opacity(0.55)))
                        }
                        .padding(2)
                        .background(RoundedRectangle(cornerRadius: 8).stroke(Color.white, lineWidth: color == c ? 3 : 0))
                    }
                    .buttonStyle(Squish())
                    Button { store.buyPaint(c) } label: {
                        HStack(spacing: 1) {
                            Image(systemName: "plus").font(.system(size: 8, weight: .black)).foregroundColor(.white)
                            Sprite("ic_coin").frame(width: 11, height: 11)
                            Text("\(Studio.jarCoins)").font(Theme.num(10)).foregroundColor(.white)
                        }
                        .padding(.horizontal, 4).padding(.vertical, 2)
                        .background(Stretch(s.coins >= Studio.jarCoins ? "btn_green" : "btn_grey"))
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(L10n.t("studio.buy"))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// The gallery: finished paintings on the wall of Igor's hall, frames bought for coins.
struct GalleryPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat

    var body: some View {
        let s = store.state
        let col = (width - 32 - 10) / 2
        PopupCard(title: L10n.t("gallery.title"), width: width, close: { store.overlay = nil }) {
            ZStack {
                if let bg = Art.ui("gallery_hall") {
                    Image(uiImage: bg).resizable().aspectRatio(contentMode: .fill)
                        .frame(width: width - 32, height: PopupHost.compact ? 380 : 470).clipped()
                }
                let grid = LazyVGrid(columns: [GridItem(.fixed(col)), GridItem(.fixed(col))], spacing: 10) {
                    ForEach(0..<Studio.paintings, id: \.self) { p in cell(p, col) }
                }
                .padding(.vertical, 10)
                if RootView.forcedInsets != nil { grid } else { ScrollView(.vertical, showsIndicators: false) { grid } }
            }
            .frame(width: width - 32, height: PopupHost.compact ? 380 : 470)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func cell(_ p: Int, _ w: CGFloat) -> some View {
        let g = store.game, s = store.state
        let done = s.paintingsDone.contains(p)
        let f = g.frame(of: p)
        return VStack(spacing: 3) {
            ZStack {
                Sprite(done ? "painting_\(p)" : "painting_\(p)_line").frame(width: w * 0.7, height: w * 0.7)
                    .opacity(done ? 1 : 0.45)
                Sprite("gallery_frame_\(f)").frame(width: w * 0.95, height: w * 0.95)
                if !done { Image(systemName: "lock.fill").font(.system(size: 20, weight: .black)).foregroundColor(Theme.ink.opacity(0.6)) }
            }
            .frame(width: w, height: w * 0.95)
            if done, f + 1 < Studio.frameCoins.count {
                CoinCostButton(price: Studio.frameCoins[f + 1], have: s.coins, label: "↑", size: 11) { store.buyFrame(p, f + 1) }
            }
        }
    }
}

/// «Банка удачи»: one honest draw at a time, odds always on screen, 5 a day.
struct LotteryPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @State private var last: OrderReward?
    @State private var open = false

    var body: some View {
        let g = store.game, s = store.state
        PopupCard(title: L10n.t("lottery.title"), width: width, close: { store.overlay = nil }) {
            ZStack {
                Sprite("lottery_jar").frame(width: 140, height: 140).opacity(open ? 0.35 : 1)
                if open, let r = last {
                    ZStack {
                        Sprite("lottery_capsule").frame(width: 150, height: 110)
                        HStack(spacing: 2) {
                            Sprite(OrderCard.icon(r)).frame(width: 48, height: 48)
                            if let n = OrderCard.amount(r) { Outlined(text: "\(n)", size: 20) }
                        }
                    }
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(height: 150)
            Text(L10n.t("lottery.odds")).font(Theme.font(12)).foregroundColor(Theme.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 4) {
                ForEach(Array(Lottery.prizes.enumerated()), id: \.offset) { _, p in
                    VStack(spacing: 1) {
                        HStack(spacing: 1) {
                            Sprite(OrderCard.icon(p.reward)).frame(width: 26, height: 26)
                            if let n = OrderCard.amount(p.reward) { Text("\(n)").font(Theme.num(12)).foregroundColor(Theme.ink) }
                        }
                        Text("\(p.weight * 100 / Lottery.totalWeight)%").font(Theme.num(11)).foregroundColor(.white)
                            .padding(.horizontal, 6).background(Capsule().fill(Theme.ink.opacity(0.6)))
                    }
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            Text(L10n.t("lottery.left", g.lotteryLeft)).font(Theme.font(12)).foregroundColor(Theme.ink)
            if g.lotteryLeft > 0 {
                CoinCostButton(price: Lottery.ticketCoins, have: s.coins, label: L10n.t("lottery.draw"), size: 15) {
                    withAnimation(.easeOut(duration: 0.15)) { open = false }
                    if let r = store.drawLottery() {
                        last = r
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { open = true }
                    }
                }
            }
        }
    }
}
