import Foundation

/// Шаг обучения первых минут. UI подсвечивает цель шага и показывает реплику Плюм по ключу `line`.
public enum TutorialStep: String, Codable, CaseIterable {
    case intro          // комикс-вступление
    case tapGenerator   // «Тапни по ведёрку краски!»
    case tapAgain       // ещё раз, чтобы появилась пара
    case mergeTwo       // перетащи одно на другое
    case deliverOrder   // отдай Мэру Уиллоу
    case watchWave      // волна краски раскрашивает фонтан
    case openGift       // подарок из слияния
    case clearFog       // слей рядом с туманом
    case energyHint     // объяснение энергии (после 15 тапов)
    case done

    /// Ключ реплики Плюм в story_*.json.
    public var line: String { "tut.\(rawValue)" }

    /// Шаги, которые блокируют остальной интерфейс (жёсткое обучение). Остальные мягкие: подсказка без блокировки.
    public var isBlocking: Bool {
        switch self {
        case .tapGenerator, .tapAgain, .mergeTwo, .deliverOrder: return true
        default: return false
        }
    }
}

/// Фича, которая открывается позже, с отдельным коротким представлением от Плюм.
public enum FeatureIntro: String, Codable, CaseIterable {
    case ice, boxes, combo, bubble, visitors, pinata, storage, miniGame, colors, race, album, market, dailyTasks

    /// Уровень игрока, с которого фича появляется (colors открываются со 2-й локации).
    public var level: Int {
        switch self {
        case .ice: return 1
        case .boxes: return 2
        case .combo: return 2
        case .bubble: return 3
        case .visitors: return 3
        case .storage: return 3
        case .pinata: return 4
        case .miniGame: return 5
        case .dailyTasks: return 5
        case .colors: return 6
        case .market: return 6
        case .race: return 6
        case .album: return 7
        }
    }

    public var line: String { "intro.\(rawValue)" }
}

/// Состояние обучения. Хранится отдельно от GameState и двигается только событиями ядра.
public struct TutorialState: Codable, Equatable {
    public internal(set) var step: TutorialStep = .intro
    public private(set) var seenFeatures: [FeatureIntro] = []
    public private(set) var taps: Int = 0
    public var skippedIntro = false

    public init() {}

    enum CodingKeys: String, CodingKey { case step, seenFeatures, taps, skippedIntro }

    /// Lenient: unknown steps or missing fields never restart the tutorial for veterans.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let raw = (try? c.decodeIfPresent(String.self, forKey: .step)) ?? nil
        step = raw.flatMap(TutorialStep.init(rawValue:)) ?? (raw == nil ? .intro : .done)
        seenFeatures = ((try? c.decodeIfPresent([String].self, forKey: .seenFeatures)) ?? nil)?
            .compactMap(FeatureIntro.init(rawValue:)) ?? []
        taps = ((try? c.decodeIfPresent(Int.self, forKey: .taps)) ?? nil) ?? 0
        skippedIntro = ((try? c.decodeIfPresent(Bool.self, forKey: .skippedIntro)) ?? nil) ?? false
    }

    public var isDone: Bool { step == .done }

    /// A save that is clearly past the tutorial (lost tutorial file).
    public mutating func markDone() { step = .done }

    /// Комикс закончился или пропущен.
    public mutating func finishIntro(skipped: Bool = false) {
        guard step == .intro else { return }
        skippedIntro = skipped
        step = .tapGenerator
    }

    /// Тап по генератору (UI зовёт после успешного tap на генераторе).
    public mutating func generatorTapped() {
        taps += 1
        switch step {
        case .tapGenerator: step = .tapAgain
        case .tapAgain: step = .mergeTwo
        case .energyHint where taps >= 15: step = .done
        default: break
        }
    }

    /// Двигает обучение по событиям ядра. Возвращает новый шаг, если он сменился.
    @discardableResult
    public mutating func observe(_ events: [GameEvent]) -> TutorialStep? {
        let before = step
        for e in events {
            switch (step, e) {
            case (.mergeTwo, .merged), (.mergeTwo, .lucky), (.mergeTwo, .mergedFive):
                step = .deliverOrder
            case (.deliverOrder, .orderDelivered):
                step = .watchWave
            case (.watchWave, .objectRestored):
                step = .openGift
            case (.openGift, .giftOpened), (.openGift, .giftMerged):
                step = .clearFog
            case (.clearFog, .fogThinned), (.clearFog, .fogCleared):
                step = .energyHint
            default: break
            }
        }
        if step == .energyHint && taps >= 15 { step = .done }
        return step == before ? nil : step
    }

    /// Мягкие шаги можно пропустить (если игрок сделал что-то другое или закрыл подсказку).
    public mutating func skipSoftStep() {
        guard !step.isBlocking, step != .intro, step != .done else { return }
        let all = TutorialStep.allCases
        if let i = all.firstIndex(of: step), i + 1 < all.count { step = all[i + 1] }
    }

    /// Фичи, которые пора представить на этом уровне (каждая один раз). Не мешают жёсткому обучению.
    /// One intro at a time, only for features the build actually shows. The rest wait their turn.
    public mutating func nextFeatureIntro(level: Int, available: Set<FeatureIntro>) -> FeatureIntro? {
        guard !step.isBlocking, step != .intro else { return nil }
        guard let f = FeatureIntro.allCases.first(where: { available.contains($0) && $0.level <= level && !seenFeatures.contains($0) })
        else { return nil }
        seenFeatures.append(f)
        return f
    }

    public mutating func featuresToIntroduce(level: Int) -> [FeatureIntro] {
        guard !step.isBlocking, step != .intro else { return [] }
        let due = FeatureIntro.allCases.filter { $0.level <= level && !seenFeatures.contains($0) }
        seenFeatures += due
        return due
    }
}

/// Сюжет: главы по локациям. Ключи реплик лежат в story_*.json.
public enum Story {
    /// Кадры комикса-вступления: картинка и ключ подписи.
    public static let introPanels: [(image: String, line: String)] = (1...5).map { ("intro_\($0)", "intro.panel\($0)") }

    /// Реплики главы: вход, улика (на половине объектов), финал.
    public static func chapterLines(_ location: String) -> (enter: String, clue: String, finale: String) {
        ("ch.\(location).enter", "ch.\(location).clue", "ch.\(location).finale")
    }

    /// Картинка финала главы.
    public static func finaleImage(_ location: String) -> String { "finale_\(location)" }

    /// Когда показывать улику: восстановлена половина объектов локации.
    public static func clueDue(restored: Int, total: Int) -> Bool { restored == max(1, total / 2) }
}
