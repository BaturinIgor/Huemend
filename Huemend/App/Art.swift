//
//  Art.swift
//  Igor's Gemini art, cut by tools/cut_art.py into Resources/Sprites (webp) and Resources/Scenes (jpg).
//  Nothing here is drawn in code: every picture comes from a file.
//

import SwiftUI
import UIKit
import HueCore

enum Art {
    private static var cache: [String: UIImage] = [:]
    private static let lock = NSLock()

    /// Sprite by name (no extension). Nil when the file is missing.
    static func ui(_ name: String) -> UIImage? {
        lock.lock(); defer { lock.unlock() }
        if let img = cache[name] { return img }
        let path = Bundle.main.path(forResource: name, ofType: "webp", inDirectory: "Sprites")
            ?? Bundle.main.path(forResource: name, ofType: "jpg", inDirectory: "Scenes")
        guard let path, let img = UIImage(contentsOfFile: path) else { return nil }
        cache[name] = img
        return img
    }

    static func has(_ name: String) -> Bool { ui(name) != nil }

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
    let name: String
    var corner: CGFloat = 0.32
    init(_ name: String, corner: CGFloat = 0.32) { self.name = name; self.corner = corner }

    var body: some View {
        if let src = Art.ui(name), let cg = src.cgImage {
            let img = UIImage(cgImage: cg, scale: 3, orientation: .up)
            let w = img.size.width, h = img.size.height
            Image(uiImage: img)
                .resizable(capInsets: EdgeInsets(top: h * corner, leading: w * corner, bottom: h * corner, trailing: w * corner),
                           resizingMode: .stretch)
        } else {
            Color.clear
        }
    }
}

/// Round portrait of a villager: the head of the master picture, cropped in code (Igor's call).
struct Portrait: View {
    let villager: String
    var mood: String = "master"
    var body: some View {
        GeometryReader { geo in
            let s = geo.size.width
            if let img = Art.ui("vil_\(villager)_\(mood)") ?? Art.ui("vil_\(villager)_master") {
                Image(uiImage: img).resizable().aspectRatio(contentMode: .fit)
                    .frame(width: s * 1.9)
                    .offset(x: -s * 0.45, y: s * 0.62)
                    .frame(width: s, height: s, alignment: .top)
                    .clipShape(Circle())
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

enum Theme {
    static let ink = Color(red: 0.33, green: 0.20, blue: 0.13)
    static let cream = Color(red: 0.99, green: 0.95, blue: 0.86)
    static let dim = Color.black.opacity(0.45)

    static func font(_ size: CGFloat) -> Font { .custom("Nunito-Black", size: size) }
}

/// Text with a soft dark outline so numbers read on any art.
struct Outlined: View {
    let text: String
    var size: CGFloat = 16
    var color: Color = .white
    var body: some View {
        Text(text)
            .font(Theme.font(size))
            .foregroundColor(color)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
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
