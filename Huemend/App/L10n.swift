//
//  L10n.swift
//  UI strings live in Resources/l10n.json ({"en": {...}, "ru": {...}, ...}); story and tutorial lines
//  come from HueCore StoryLines. Missing keys fall back to English, never to the raw key in release.
//

import Foundation
import HueCore

enum L10n {
    static let languages = ["en", "ru", "de", "fr", "es", "it", "pt", "nl", "sv", "pl", "tr", "uk",
                            "ar", "id", "th", "vi", "ja", "ko", "zh-Hans", "zh-Hant", "hi", "ms"]

    private static var table: [String: [String: String]] = {
        guard let url = Bundle.main.url(forResource: "l10n", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let t = try? JSONDecoder().decode([String: [String: String]].self, from: data) else { return [:] }
        return t
    }()

    /// Test hook: screenshot runs switch the language without restarting.
    static var override: String?

    static var lang: String {
        if let override { return override }
        let pref = Locale.preferredLanguages.first ?? "en"
        if pref.hasPrefix("zh") {
            return (pref.contains("Hant") || pref.contains("TW") || pref.contains("HK")) ? "zh-Hant" : "zh-Hans"
        }
        let code = String(pref.prefix(while: { $0 != "-" && $0 != "_" }))
        return languages.contains(code) ? code : "en"
    }

    static var isRTL: Bool { lang == "ar" }

    static func t(_ key: String) -> String {
        let l = lang
        if let s = table[l]?[key] { return s }
        let story = StoryLines.line(key, lang: l)
        if story != key { return story }
        if let s = table["en"]?[key] { return s }
        return key
    }

    static func t(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), locale: Locale(identifier: lang), arguments: args)
    }

    /// Short number: 1.2K, 34K, 1.5M.
    static func num(_ n: Int, shortFrom: Int = 10_000) -> String {
        if n < shortFrom { return "\(n)" }
        if n < 1_000_000 { return String(format: "%.1fK", Double(n) / 1000).replacingOccurrences(of: ".0K", with: "K") }
        return String(format: "%.1fM", Double(n) / 1_000_000).replacingOccurrences(of: ".0M", with: "M")
    }

    /// "30h 24m" / "30 ч 24 мин" in the game's language (units the player can't misread).
    static func duration(_ seconds: TimeInterval, maxUnits: Int = 2) -> String {
        let f = DateComponentsFormatter()
        f.unitsStyle = .abbreviated
        f.maximumUnitCount = maxUnits
        f.allowedUnits = seconds >= 3600 ? [.day, .hour, .minute] : [.minute, .second]
        var cal = Calendar(identifier: .gregorian)
        cal.locale = Locale(identifier: lang)
        f.calendar = cal
        return f.string(from: max(0, seconds)) ?? ""
    }
}
