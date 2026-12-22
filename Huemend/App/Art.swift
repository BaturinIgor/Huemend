//
//  Art.swift
//  Igor's Gemini art, cut by tools/cut_art.py into Resources/Sprites (webp) and Resources/Scenes (jpg).
//  Nothing here is drawn in code: every picture comes from a file.
//

import SwiftUI
import UIKit
import HueCore

enum Art {
    /// Decoded pictures, evicted by cost (bytes) and on memory warnings.
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.totalCostLimit = 140 * 1024 * 1024
        return c
    }()
    /// File paths found once; a missing name is remembered too, so `has` never touches the disk twice.
    private static var paths: [String: String?] = [:]
    private static let lock = NSLock()

    private static func path(_ name: String) -> String? {
        lock.lock(); defer { lock.unlock() }
        if let p = paths[name] { return p }
        let p = Bundle.main.path(forResource: name, ofType: "webp", inDirectory: "Sprites")
            ?? Bundle.main.path(forResource: name, ofType: "jpg", inDirectory: "Scenes")
        paths[name] = .some(p)
        return p
    }

    /// Sprite by name (no extension). Nil when the file is missing.
    static func ui(_ name: String) -> UIImage? {
        if let img = cache.object(forKey: name as NSString) { return img }
        guard let p = path(name), let raw = UIImage(contentsOfFile: p) else { return nil }
        // decode now (webp is lazy), so the first draw doesn't stall the render
        let img = raw.preparingForDisplay() ?? raw
        let px = Int(img.size.width * img.scale * img.size.height * img.scale) * 4
        cache.setObject(img, forKey: name as NSString, cost: px)
        return img
    }

    private static let warmQueue = DispatchQueue(label: "huemend.art.warm", qos: .utility)

    /// Decodes a screen's pictures in the background before it opens (first-open spikes were 100–350 ms).
    static func prewarm(_ names: [String]) {
        warmQueue.async { for n in names where cache.object(forKey: n as NSString) == nil { _ = ui(n) } }
    }

    static let eventArt: [String] = {
        var n = ["wheel_disc", "wheel_paw", "wheel_pointer", "drip_board", "trail_board", "trail_token", "drip_rainbow",
                 "race_plum", "race_banner", "ms_gift", "card_back", "card_joker", "panel_paper", "panel", "btn_purple",
                 "tab_on", "tab_off", "ui_album", "brush_1", "brush_3", "ic_info"]
        n += (0..<4).flatMap { ["race_chest_\($0)", "race_chest_\($0)_open", "pack_\($0)", "pack_\($0)_open1", "pack_\($0)_open2"] }
        n += (0..<5).map { "card_frame_\($0)" }
        n += (1...12).map { String(format: "album_cover_%02d", $0) }
        n += (1...6).map { "dice_\($0)" }
        return n
    }()

    static func has(_ name: String) -> Bool { path(name) != nil }

    /// Candy colour of a paint splash for an item: its paint colour, else the chain's own hue.
    static func splash(_ item: Item?) -> Color {
        if let c = item?.color {
            switch c {
            case .red: return Color(red: 0.98, green: 0.33, blue: 0.36)
            case .yellow: return Color(red: 1.0, green: 0.82, blue: 0.22)
            case .blue: return Color(red: 0.30, green: 0.60, blue: 1.0)
            case .orange: return Color(red: 1.0, green: 0.58, blue: 0.20)
            case .green: return Color(red: 0.36, green: 0.82, blue: 0.40)
            case .purple: return Color(red: 0.70, green: 0.42, blue: 0.95)
            }
        }
        switch item?.chain ?? "" {
        case "flower": return Color(red: 1.0, green: 0.48, blue: 0.70)
        case "bake": return Color(red: 1.0, green: 0.70, blue: 0.35)
        case "fruit": return Color(red: 0.98, green: 0.38, blue: 0.40)
        case "tea": return Color(red: 0.45, green: 0.80, blue: 0.45)
        case "gem": return Color(red: 0.62, green: 0.45, blue: 1.0)
        case "sea": return Color(red: 0.30, green: 0.75, blue: 0.95)
        case "star": return Color(red: 1.0, green: 0.85, blue: 0.30)
        case "wood": return Color(red: 0.85, green: 0.60, blue: 0.35)
        default: return Color(red: 0.95, green: 0.45, blue: 0.85)
        }
    }

    /// Sprite name of an item: coloured sheet when it exists, natural otherwise.
    static func itemName(_ item: Item) -> String {
        let tier = max(0, min(9, item.tier))
        if let c = item.color {
            let n = "\(item.chain)_\(tier)_\(c.rawValue)"
            if has(n) { return n }
        }
        return "\(item.chain)_\(tier)"
    }

    static func generatorName(_ g: Generator) -> String { "gen_\(g.chain)_\(max(0, min(4, g.tier)))" }

    static func pieceName(_ p: Piece) -> String? {
        switch p {
        case .item(let i): return itemName(i)
        case .generator(let g): return generatorName(g)
        case .gift(let t): return "gift_\(max(0, min(3, t)))"
        case .fog(let layers, _): return layers >= 2 ? "fog_2" : "fog_1"
        case .pinata: return "pinata"
        case .visitor(let v): return "visitor_\(v.kind)"
        case .chest(let k, let t): return "chest_\(k.rawValue)_\(max(0, min(2, t)))"
        case .rainbow: return "rainbow_drop"
        case .bubble(let i, _): return itemName(i)
        }
    }
}

/// A sprite from the art set, aspect-fit.
struct Sprite: View {
    let name: String
    init(_ name: String) { self.name = name }

    var body: some View {
        if let img = Art.ui(name) {
            Image(uiImage: img).resizable().interpolation(.high).antialiased(true).aspectRatio(contentMode: .fit)
        } else {
            Color.clear
        }
    }
}

/// A sprite stretched to the whole frame (a scroll behind a title, a wheel slice).
struct FillSprite: View {
    let name: String
    init(_ name: String) { self.name = name }

    var body: some View {
        if let img = Art.ui(name) {
            Image(uiImage: img).resizable().interpolation(.high).antialiased(true)
        } else {
            Color.clear
        }
    }
}

/// Full-screen scene background (location, menu), cropped to fill without widening the layout.
struct SceneBackground: View {
    let name: String
    var body: some View {
        GeometryReader { geo in
            if let img = Art.ui(name) {
                Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: geo.size.width, height: geo.size.height).clipped()
            }
        }
        .ignoresSafeArea()
    }
}

/// Panel or button art stretched to any size: corners stay, the middle stretches.
struct Stretch: View {
    private static let cache = NSCache<NSString, UIImage>()
    /// The @3x wrapper is made once per name, not on every redraw.
    static func image(_ name: String) -> UIImage? {
        if let i = cache.object(forKey: name as NSString) { return i }
        guard let src = Art.ui(name), let cg = src.cgImage else { return nil }
        let img = UIImage(cgImage: cg, scale: 3, orientation: .up)
        cache.setObject(img, forKey: name as NSString)
        return img
    }

    let name: String
    var corner: CGFloat = 0.32
    init(_ name: String, corner: CGFloat = 0.32) { self.name = name; self.corner = corner }

    var body: some View {
        if let img = Stretch.image(name) {
            let w = img.size.width, h = img.size.height
            // The caps never get bigger than the view: a small bar scales the whole frame down
            // instead of letting the corners spill past its bounds.
            GeometryReader { g in
                let k = min(1, g.size.width / max(1, 2 * w * corner + 2), g.size.height / max(1, 2 * h * corner + 2))
                Image(uiImage: img)
                    .resizable(capInsets: EdgeInsets(top: h * corner, leading: w * corner, bottom: h * corner, trailing: w * corner),
                               resizingMode: .stretch)
                    .frame(width: g.size.width / max(k, 0.05), height: g.size.height / max(k, 0.05))
                    .scaleEffect(k)
                    .frame(width: g.size.width, height: g.size.height)
            }
        } else {
            Color.clear
        }
    }
}

/// Round portrait of a villager: the head of the master picture, cropped in code (Igor's call).
struct Portrait: View {
    let villager: String
    var mood: String = "master"

    /// Head centre in each full-body picture, as fractions of the picture height (measured on the art).
    private static let head: [String: (x: CGFloat, y: CGFloat)] = [
        "brick": (0.31, 0.23), "bun": (0.28, 0.25), "gus": (0.42, 0.21), "mira": (0.34, 0.22),
        "pip": (0.35, 0.33), "plume": (0.39, 0.21), "toby": (0.37, 0.21), "willow": (0.40, 0.25)
    ]

    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width
            if let img = Art.ui("vil_\(villager)_\(mood)") ?? Art.ui("vil_\(villager)_master") {
                let d = s / 0.40
                let w = d * img.size.width / max(1, img.size.height)
                let h = Self.head[villager] ?? (0.5 * img.size.width / max(1, img.size.height), 0.22)
                Image(uiImage: img).resizable()
                    .frame(width: w, height: d)
                    .position(x: s / 2 - h.x * d + w / 2, y: s / 2 - h.y * d + d / 2)
                    .frame(width: s, height: s)
                    .background(Circle().fill(Color(red: 1, green: 0.93, blue: 0.78)))
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color(red: 0.62, green: 0.42, blue: 0.24), lineWidth: max(1.5, s * 0.05)))
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

enum Theme {
    static let ink = Color(red: 0.33, green: 0.20, blue: 0.13)
    static let cream = Color(red: 0.99, green: 0.95, blue: 0.86)
    static let gold = Color(red: 1.0, green: 0.82, blue: 0.25)
    static let dim = Color.black.opacity(0.45)

    /// Nunito has Latin, Cyrillic and Vietnamese. Scripts it lacks (Arabic, Devanagari, Thai, CJK) use the
    /// system rounded heavy face, so a line never mixes two fonts; Arabic and Hindi are a touch smaller (taller glyphs).
    /// Numbers (counters, rewards, labels): the genre's narrow round display face, same in every language.
    static func num(_ size: CGFloat) -> Font { .custom("LilitaOne", size: size) }

    static func font(_ size: CGFloat) -> Font {
        switch L10n.lang {
        case "ar", "hi": return .system(size: size * 0.9, weight: .heavy, design: .rounded)
        case "th", "ja", "ko", "zh-Hans", "zh-Hant": return .system(size: size * 0.95, weight: .heavy, design: .rounded)
        default: return .custom("Nunito-Black", size: size)
        }
    }
}

/// Text with a soft dark outline so numbers read on any art.
struct Outlined: View {
    let text: String
    var size: CGFloat = 16
    var color: Color = .white
    /// Lower shrink floor for long labels in fixed bars: a smaller word beats a cut one ("Quick…").
    var minScale: CGFloat? = nil
    var body: some View {
        Text(text)
            .font(Theme.font(size))
            .foregroundColor(color)
            .lineLimit(1)
            .minimumScaleFactor(minScale ?? max(0.5, 11 / size))   // r5: never below 11 pt unless asked
            .shadow(color: Theme.ink.opacity(0.9), radius: 0, x: 1, y: 1)
            .shadow(color: Theme.ink.opacity(0.9), radius: 0, x: -1, y: -1)
            .shadow(color: Theme.ink.opacity(0.9), radius: 0, x: 1, y: -1)
            .shadow(color: Theme.ink.opacity(0.9), radius: 0, x: -1, y: 1)
    }
}

/// Button skinned with one of the art buttons (btn_green, btn_orange...).
struct ArtButton: View {
    let title: String
    var skin: String = "btn_green"
    var icon: String? = nil
    var size: CGFloat = 18
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: { Sound.play(.click); action() }) {
            HStack(spacing: 6) {
                if let icon { Sprite(icon).frame(width: size * 1.3, height: size * 1.3) }
                Outlined(text: title, size: size)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Stretch(enabled ? skin : "btn_grey"))
        }
        .buttonStyle(Squish())
        .disabled(!enabled)
    }
}

/// Press feel: squash on touch, spring back.
struct Squish: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
    }
}
