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

/// «Мастерская красок» as its own full screen: the painting fills the screen, pinch to zoom,
/// drag to move, tap an area to paint it. Numbers keep one on-screen size at any zoom, and small
/// areas get their numbers once you zoom in. The six jars stand in the wooden tray at the bottom;
/// the chosen one lifts up in a halo. The lens jumps to the next area of the chosen paint.
struct StudioScreen: View {
    @ObservedObject var store: GameStore
    let size: CGSize
    let safeTop: CGFloat
    let safeBottom: CGFloat
    @State private var color = 1
    @State private var zoom: CGFloat = 1
    @State private var zoomBase: CGFloat = 1
    @State private var pan: CGSize = .zero
    @State private var panBase: CGSize = .zero
    @State private var wrong: CGPoint?
    @State private var pulse = false
    @State private var popAt: CGPoint?
    @State private var pops = 0
    /// A finished painting opened from the strip to admire (nil = the one being painted).
    @State private var viewing: Int?

    static let maxZoom: CGFloat = 4

    var body: some View {
        let g = store.game, s = store.state
        let trayH: CGFloat = 128
        let topH: CGFloat = 58
        let stripH: CGFloat = 62
        let side = min(size.width - 12, size.height - safeTop - topH - stripH - trayH - safeBottom - 22)
        ZStack {
            SceneBackground(name: "gallery_hall").overlay(Theme.ink.opacity(0.35).ignoresSafeArea())
            VStack(spacing: 6) {
                topBar.frame(height: topH)
                strip.frame(height: stripH)
                if let v = viewing {
                    Spacer(minLength: 0)
                    admire(v, side: side)
                    Spacer(minLength: 0)
                    Color.clear.frame(height: trayH)
                } else if g.studioAllDone {
                    Spacer()
                    Text(L10n.t("studio.alldone")).font(Theme.font(16)).foregroundColor(.white).multilineTextAlignment(.center)
                    ArtButton(title: L10n.t("gallery.title"), skin: "btn_green", size: 18, enabled: true) { store.present(.gallery) }
                    Spacer()
                } else if let data = PaintData.load(s.paintIndex) {
                    Spacer(minLength: 0)
                    canvas(data, side: side)
                    Spacer(minLength: 0)
                    tray(data).frame(height: trayH)
                }
            }
            .padding(.top, safeTop)
            .padding(.bottom, max(safeBottom, 8))
        }
        .frame(width: size.width, height: size.height)
        .onAppear {
            guard RootView.forcedInsets == nil else { return }
            // r11 heat: the number badges beat for ~15 s after the screen opens, then rest
            guard !Calm.on else { return }
            withAnimation(.easeInOut(duration: 0.8).repeatCount(19, autoreverses: true)) { pulse = true }
        }
    }

    // MARK: top

    private var topBar: some View {
        let s = store.state
        let total = PaintData.load(s.paintIndex)?.regions.count ?? 1
        return HStack(spacing: 8) {
            Button { Sound.play(.click); store.overlay = nil } label: { Sprite("btn_close").frame(width: 42, height: 42) }
                .buttonStyle(Squish()).accessibilityLabel(L10n.t("btn.close"))
            Outlined(text: L10n.t("studio.title"), size: 20)
                .padding(.horizontal, 16).padding(.vertical, 5)
                .background(Stretch("btn_purple", corner: 0.3))
            Spacer(minLength: 0)
            VStack(spacing: 2) {
                HStack(spacing: 3) {
                    Outlined(text: "\(s.paintFilled.count)/\(total)", size: 13)
                    Sprite("ic_gem").frame(width: 16, height: 16)
                    Outlined(text: "+\(Studio.doneGems)", size: 13)
                }
                ZStack(alignment: .leading) {
                    Stretch("bar_empty", corner: 0.45)
                    Stretch("bar_gold", corner: 0.45).frame(width: max(10, 96 * CGFloat(s.paintFilled.count) / CGFloat(max(1, total))))
                }
                .frame(width: 96, height: 12)
            }
            .environment(\.layoutDirection, .leftToRight)
            if !s.paintingsDone.isEmpty {
                Button { Sound.play(.click); store.present(.gallery) } label: {
                    Sprite("gallery_frame_1").frame(width: 40, height: 40)
                }
                .buttonStyle(Squish()).accessibilityLabel(L10n.t("gallery.title"))
            }
        }
        .padding(.horizontal, 10)
    }

    // MARK: paintings strip

    /// All six paintings: done ones in colour with a tick, the current one with its progress ring,
    /// later ones as grey line art with a lock. Tap a done one to look at it.
    private var strip: some View {
        let s = store.state
        let total = PaintData.load(s.paintIndex)?.regions.count ?? 1
        return HStack(spacing: 6) {
            Outlined(text: "\(s.paintingsDone.count)/\(Studio.paintings)", size: 14)
            ForEach(0..<Studio.paintings, id: \.self) { p in
                let done = s.paintingsDone.contains(p)
                let current = p == s.paintIndex && !done
                Button {
                    Sound.play(.click)
                    withAnimation(.easeInOut(duration: 0.25)) {
                        viewing = done ? p : nil
                        zoom = 1; zoomBase = 1; pan = .zero; panBase = .zero
                    }
                } label: {
                    ZStack {
                        Sprite(done ? "painting_\(p)" : "painting_\(p)_line").frame(width: 46, height: 46)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .saturation(done || current ? 1 : 0).opacity(done || current ? 1 : 0.55)
                        RoundedRectangle(cornerRadius: 6)
                            .stroke((viewing == p || (viewing == nil && current)) ? Theme.gold : Color.white.opacity(0.7),
                                    lineWidth: (viewing == p || (viewing == nil && current)) ? 3 : 1.5)
                            .frame(width: 48, height: 48)
                        if done {
                            Sprite("badge_check").frame(width: 18, height: 18).offset(x: 18, y: -18)
                        } else if current {
                            Outlined(text: "\(s.paintFilled.count * 100 / max(1, total))%", size: 11)
                                .padding(.horizontal, 4).background(Capsule().fill(Theme.ink.opacity(0.65)))
                                .offset(y: 18)
                        } else {
                            Image(systemName: "lock.fill").font(.system(size: 14, weight: .black)).foregroundColor(.white)
                                .shadow(color: Theme.ink, radius: 1)
                        }
                    }
                    .frame(width: 50, height: 52)
                }
                .buttonStyle(Squish())
                .disabled(!done && !current)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 4)
        .background(Capsule().fill(Theme.ink.opacity(0.45)))
        .environment(\.layoutDirection, .leftToRight)
    }

    /// A finished painting, full colour in its gallery frame, with a soft halo. Zoom works here too.
    private func admire(_ p: Int, side: CGFloat) -> some View {
        ZStack {
            HaloGlow(size: side * 1.1)
            Sprite("painting_\(p)").frame(width: side * 0.86, height: side * 0.86)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            Sprite("gallery_frame_\(store.game.frame(of: p))").frame(width: side, height: side)
            Twinkles(size: side, count: 5)
        }
        .frame(width: side, height: side)
        .scaleEffect(zoom).offset(pan)
        .gesture(MagnificationGesture()
            .onChanged { v in zoom = min(Self.maxZoom, max(1, zoomBase * v)) }
            .onEnded { _ in zoomBase = zoom })
    }

    // MARK: canvas

    private func canvas(_ data: PaintData, side: CGFloat) -> some View {
        let s = store.state
        let filled = s.paintFilled
        let maskImg = data.cachedMask(filled: filled)
        let left = Set(1...max(1, data.regions.count)).subtracting(filled)
        // smaller areas get a number as you zoom in (r is the inner radius at 512 px)
        let minR = 6 / zoom
        let shown = data.regions.enumerated().filter { left.contains($0.offset + 1) && $0.element.c == color && $0.element.r >= minR }
        let k = side / CGFloat(PaintData.side)
        return ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                Color.white
                if let line = Art.ui("painting_\(s.paintIndex)_line") {
                    Image(uiImage: line).resizable().frame(width: side, height: side)
                }
                if let col = Art.ui("painting_\(s.paintIndex)"), let m = maskImg {
                    Image(uiImage: col).resizable().frame(width: side, height: side)
                        .mask(Image(uiImage: m).resizable().frame(width: side, height: side).luminanceToAlpha())
                }
                ForEach(shown, id: \.offset) { _, r in
                    Text("\(r.c + 1)")
                        .font(Theme.num(12)).foregroundColor(.white)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(PaintColors.all[r.c]))
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                        .scaleEffect((pulse ? 1.1 : 0.94) / zoom)
                        // a badge of an area at the very edge stays whole inside the frame
                        .position(x: min(side - 12 / zoom, max(12 / zoom, CGFloat(r.x) * k)),
                                  y: min(side - 12 / zoom, max(12 / zoom, CGFloat(r.y) * k)))
                }
                if let p = popAt {
                    BurstPop(trigger: pops, sprite: "paint_burst_\(min(3, color % 4))", size: 70 / zoom).position(p)
                }
            }
            .frame(width: side, height: side)
            .scaleEffect(zoom)
            .offset(pan)
            .allowsHitTesting(false)
            if let w = wrong {
                Image(systemName: "xmark.circle.fill").font(.system(size: 26, weight: .black)).foregroundColor(.red)
                    .position(w).transition(.opacity)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.gold, lineWidth: 4))
        .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
        .contentShape(Rectangle())
        .gesture(
            SimultaneousGesture(
                MagnificationGesture()
                    .onChanged { v in zoom = min(Self.maxZoom, max(1, zoomBase * v)); clampPan(side) }
                    .onEnded { _ in zoomBase = zoom; panBase = pan },
                DragGesture(minimumDistance: 8)
                    .onChanged { v in
                        pan = CGSize(width: panBase.width + v.translation.width, height: panBase.height + v.translation.height)
                        clampPan(side)
                    }
                    .onEnded { _ in panBase = pan }
            )
        )
        .simultaneousGesture(SpatialTapGesture().onEnded { v in tap(data, at: v.location, side: side) })
        .accessibilityLabel(L10n.t("studio.title"))
    }

    /// Screen point in the canvas → point on the unzoomed painting.
    private func unzoom(_ p: CGPoint, _ side: CGFloat) -> CGPoint {
        let c = side / 2
        return CGPoint(x: (p.x - c - pan.width) / zoom + c, y: (p.y - c - pan.height) / zoom + c)
    }

    private func clampPan(_ side: CGFloat) {
        let lim = side * (zoom - 1) / 2
        pan = CGSize(width: min(lim, max(-lim, pan.width)), height: min(lim, max(-lim, pan.height)))
    }

    private func tap(_ data: PaintData, at screen: CGPoint, side: CGFloat) {
        let p = unzoom(screen, side)
        let id = data.label(atX: p.x / side, y: p.y / side)
        guard id > 0, data.regions.indices.contains(id - 1), !store.state.paintFilled.contains(id) else { return }
        let r = data.regions[id - 1]
        if r.c != color {
            // the area wants another paint: switch to it so the next tap works
            Sound.play(.fail)
            withAnimation { wrong = screen; color = r.c }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { withAnimation { wrong = nil } }
            return
        }
        let before = (store.state.paintFilled.count, store.state.paintIndex)
        store.fillRegion(id, color: r.c, total: data.regions.count)
        if store.state.paintFilled.count != before.0 || store.state.paintIndex != before.1 {
            popAt = p; pops += 1
        }
    }

    /// Zoom onto the biggest area still waiting for the chosen paint.
    private func findNext(_ data: PaintData, side: CGFloat) {
        let filled = Set(store.state.paintFilled)
        guard let r = data.regions.enumerated().filter({ !filled.contains($0.offset + 1) && $0.element.c == color })
            .max(by: { $0.element.r < $1.element.r })?.element else { return }
        let k = side / CGFloat(PaintData.side)
        let z: CGFloat = r.r < 8 ? 3 : 2
        withAnimation(.easeInOut(duration: 0.45)) {
            zoom = z; zoomBase = z
            pan = CGSize(width: (side / 2 - CGFloat(r.x) * k) * z, height: (side / 2 - CGFloat(r.y) * k) * z)
            clampPan(side)
            panBase = pan
        }
    }

    // MARK: tray

    private func tray(_ data: PaintData) -> some View {
        let s = store.state
        let leftByColor = Dictionary(grouping: data.regions.enumerated().filter { !s.paintFilled.contains($0.offset + 1) }, by: { $0.element.c })
        let w = min(size.width - 16, 520)
        let side = min(size.width - 12, size.height - safeTop - 58 - 62 - 128 - safeBottom - 22)
        let slot = (w - 70) / CGFloat(Studio.colors)
        return HStack(spacing: 4) {
            ZStack {
                Sprite("storage_tray").frame(width: w - 60, height: 78).offset(y: 14)
                HStack(spacing: 0) {
                    ForEach(0..<Studio.colors, id: \.self) { c in
                        let need = leftByColor[c]?.count ?? 0
                        VStack(spacing: 2) {
                            Button { Sound.play(.click); withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { color = c } } label: {
                                ZStack(alignment: .bottomTrailing) {
                                    Sprite("paint_jar_\(c)").frame(width: slot * 0.95, height: slot * 0.95)
                                        .opacity(need == 0 ? 0.4 : 1)
                                    Outlined(text: "\(store.game.paintFills(c))", size: 12)
                                        .padding(.horizontal, 5)
                                        .background(Capsule().fill(Theme.ink.opacity(0.7)))
                                }
                                // fixed box: the halo of the picked jar must not push its buy button down
                                .frame(width: slot, height: slot * 0.95)
                                .background { if color == c { HaloGlow(color: PaintColors.all[c], size: slot * 1.2) } }
                                .offset(y: color == c ? -10 : 0)
                            }
                            .buttonStyle(Squish())
                            .accessibilityLabel("\(c + 1)")
                            Button { store.buyPaint(c) } label: {
                                HStack(spacing: 1) {
                                    Outlined(text: "+", size: 11)
                                    Sprite("ic_coin").frame(width: 12, height: 12)
                                    Outlined(text: "\(Studio.jarCoins)", size: 11)
                                }
                                .padding(.horizontal, 5).padding(.vertical, 2)
                                .background(Stretch(s.coins >= Studio.jarCoins ? "btn_green" : "btn_grey", corner: 0.4))
                            }
                            .buttonStyle(Squish())
                            .accessibilityLabel(L10n.t("studio.buy"))
                        }
                        .frame(width: slot)
                    }
                }
            }
            .frame(width: w - 60)
            Button { Sound.play(.click); findNext(data, side: side) } label: {
                ZStack {
                    Sprite("order_slot").frame(width: 50, height: 50)
                    Image(systemName: "magnifyingglass").font(.system(size: 20, weight: .black)).foregroundColor(Theme.ink)
                }
            }
            .buttonStyle(Squish())
        }
        .frame(width: w)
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
/// The jar stands in the tea garden in a halo; nine prizes sit in a 3×3 grid (the gold pack is the
/// jackpot, always glowing). The luck meter fills with every draw and the 10th is the jackpot.
/// A draw shakes the jar, then the reveal: rays spin, the capsule bursts, the prize bounces in.
struct LotteryPopup: View {
    @ObservedObject var store: GameStore
    let width: CGFloat
    @State private var last: OrderReward?
    @State private var reveal = false
    @State private var shake = false
    @State private var pops = 0
    @State private var spin = false
    @State private var odds = false
    @State private var busy = false

    var body: some View {
        let g = store.game, s = store.state
        let w = width - 32
        let h: CGFloat = PopupHost.compact ? 170 : 210
        let jar = h * 0.84
        PopupCard(title: L10n.t("lottery.title"), width: width, close: { store.overlay = nil }) {
            SceneStage(scene: "loc_teagarden", width: w, height: h, focusY: 0.6) {
                ZStack {
                    HaloGlow(color: Color(red: 1, green: 0.75, blue: 0.9), size: jar * 1.3)
                    Sprite("lottery_jar").frame(width: jar, height: jar)
                        .rotationEffect(.degrees(shake ? 7 : -7), anchor: .bottom)
                        .animation(shake ? .easeInOut(duration: 0.07).repeatCount(7, autoreverses: true) : .default, value: shake)
                        .shadow(color: Theme.ink.opacity(0.4), radius: 6, y: 5)
                    Twinkles(size: jar * 1.15, count: 6)
                }
                VStack {
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(0..<Lottery.dailyTickets, id: \.self) { i in
                            Sprite("lottery_capsule").frame(width: 24, height: 18)
                                .saturation(i < g.lotteryLeft ? 1 : 0).opacity(i < g.lotteryLeft ? 1 : 0.45)
                        }
                    }
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(Capsule().fill(Theme.ink.opacity(0.5)))
                    .padding(.bottom, 8)
                }
            }
            .overlay { if reveal, let r = last { revealView(r, w: w, h: h) } }
            .overlay(alignment: .topTrailing) {
                Button { Sound.play(.click); withAnimation { odds.toggle() } } label: {
                    ZStack {
                        Circle().fill(Theme.ink.opacity(0.55)).frame(width: 34, height: 34)
                        Image(systemName: "questionmark").font(.system(size: 17, weight: .black)).foregroundColor(.white)
                    }
                }
                .buttonStyle(Squish()).padding(8)
                .accessibilityLabel(L10n.t("lottery.odds"))
            }
            luckMeter(w)
            if odds { oddsList(w) } else {
                let tile: CGFloat = PopupHost.compact ? 48 : 56
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                    ForEach(Array(Lottery.prizes.enumerated()), id: \.offset) { i, p in
                        let jackpot = i == Lottery.prizes.count - 1
                        ZStack {
                            if jackpot { HaloGlow(size: tile * 1.3) }
                            RewardTile(reward: p.reward, size: tile, look: jackpot || (reveal && last == p.reward) ? .next : .plain,
                                       beat: pops, countOne: true)
                        }
                        .frame(height: tile + 2)
                    }
                }
            }
            if g.lotteryLeft > 0 {
                CoinCostButton(price: store.game.lotteryPrice, have: s.coins, label: L10n.t("lottery.draw"), size: 17) { if !busy { draw() } }
            } else {
                Text(L10n.t("lottery.left", 0)).font(Theme.font(13)).foregroundColor(Theme.ink)
            }
        }
    }

    /// The honest odds, behind the «?»: every prize with its chance, one per line.
    private func oddsList(_ w: CGFloat) -> some View {
        VStack(spacing: 3) {
            Text(L10n.t("lottery.odds")).font(Theme.font(13)).foregroundColor(Theme.ink)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 3) {
                ForEach(Array(Lottery.prizes.enumerated()), id: \.offset) { _, p in
                    HStack(spacing: 4) {
                        Sprite(OrderCard.icon(p.reward)).frame(width: 24, height: 24)
                        Text(OrderCard.amount(p.reward).map { "\($0)" } ?? "×1").font(Theme.num(13)).foregroundColor(Theme.ink)
                        Spacer(minLength: 0)
                        Text("\(p.weight * 100 / Lottery.totalWeight)%").font(Theme.num(13)).foregroundColor(.white)
                            .padding(.horizontal, 7).background(Capsule().fill(Self.tint(p.weight)))
                    }
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.5)))
                }
            }
            Text(L10n.t("lottery.luck", Lottery.luckMax, Lottery.luckMax)).font(Theme.font(11)).foregroundColor(Theme.ink.opacity(0.8))
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
        }
        .frame(width: w)
        .onTapGesture { withAnimation { odds = false } }
    }

    private func luckMeter(_ w: CGFloat) -> some View {
        let luck = store.state.lotteryLuck
        return HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("lottery.luck", luck, Lottery.luckMax)).font(Theme.font(12)).foregroundColor(Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 2) {
                    ForEach(0..<Lottery.luckMax, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(i < luck ? Theme.gold : Theme.ink.opacity(0.18))
                            .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.ink.opacity(0.35), lineWidth: 1))
                            .frame(height: 12)
                    }
                }
            }
            ZStack {
                HaloGlow(size: 50)
                Sprite(OrderCard.icon(Lottery.jackpot)).frame(width: 34, height: 34)
            }
            .frame(width: 40, height: 40)
        }
        .frame(width: w)
        .environment(\.layoutDirection, .leftToRight)
    }

    /// The reveal over the stage: spinning rays, a burst, the prize big in the middle. Tap to close.
    private func revealView(_ r: OrderReward, w: CGFloat, h: CGFloat) -> some View {
        let jackpot = r == Lottery.jackpot
        return ZStack {
            Theme.ink.opacity(0.55)
            Sprite("frenzy_burst").frame(width: h * 1.2, height: h * 1.2)
                .rotationEffect(.degrees(spin ? 360 : 0))
                .animation(.linear(duration: 14), value: spin)   // one slow turn, then the rays rest (heat)
                .opacity(0.85)
            HaloGlow(color: jackpot ? Theme.gold : .white, size: h * 0.9)
            BurstPop(trigger: pops, sprite: "paint_burst_\(pops % 4)", size: h * 0.9)
            VStack(spacing: 4) {
                RewardTile(reward: r, size: h * 0.48, look: .next, beat: pops, countOne: true)
                if jackpot { Outlined(text: L10n.t("lottery.jackpot"), size: 22, color: Theme.gold) }
            }
            .transition(.scale(scale: 0.2).combined(with: .opacity))
            if jackpot { Twinkles(size: h, count: 6) }
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.easeOut(duration: 0.2)) { reveal = false } }
    }

    private func draw() {
        withAnimation(.easeOut(duration: 0.15)) { reveal = false }
        guard let r = store.drawLottery() else { return }
        last = r
        busy = true
        shake = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            shake = false
            pops += 1
            spin = true
            if r == Lottery.jackpot { Sound.play(.fanfare); Haptic.success() } else { Sound.play(.sparkle) }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { reveal = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { busy = false }
        }
    }

    /// Rarer prizes get warmer chips: green common → blue → purple → gold rare.
    static func tint(_ weight: Int) -> Color {
        switch weight {
        case 20...: return Color(red: 0.25, green: 0.6, blue: 0.3)
        case 10...: return Color(red: 0.2, green: 0.45, blue: 0.8)
        case 5...: return Color(red: 0.55, green: 0.3, blue: 0.75)
        default: return Color(red: 0.85, green: 0.55, blue: 0.05)
        }
    }
}
