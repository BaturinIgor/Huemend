import Foundation

/// Задание дня.
public struct Quest: Codable, Equatable {
    public enum Kind: String, Codable, CaseIterable {
        case merge, order, spawn, chest, visitor, play
    }
    public let kind: Kind
    public let target: Int
    public var progress: Int = 0

    public init(kind: Kind, target: Int) {
        self.kind = kind
        self.target = target
    }

    public var done: Bool { progress >= target }
}

extension Game {
    // MARK: - Золотой час

    /// Golden hours start at 12:00 and 20:00 on the player's own clock (round 13: they used to be
    /// 09:00 and 17:00 UTC, which is the middle of the night for half the world).
    public static let goldenStarts: [TimeInterval] = [12 * 3600, 20 * 3600]
    public static let goldenLength: TimeInterval = 60 * 60

    /// Seconds until the next golden hour starts (0 while one is on) and until the current one ends.
    public var goldenIn: TimeInterval {
        let t = now().timeIntervalSince1970 + utcOffset
        let s = t - floor(t / 86400) * 86400
        if isGoldenHour { return 0 }
        let next = Game.goldenStarts.first { $0 > s } ?? (Game.goldenStarts[0] + 86400)
        return next - s
    }
    public var goldenLeft: TimeInterval {
        let t = now().timeIntervalSince1970 + utcOffset
        let s = t - floor(t / 86400) * 86400
        guard let start = Game.goldenStarts.first(where: { s >= $0 && s < $0 + Game.goldenLength }) else { return 0 }
        return start + Game.goldenLength - s
    }

    /// Золотой час: удача ×2 и двойные очки гонки.
    public var isGoldenHour: Bool {
        let t = now().timeIntervalSince1970 + utcOffset
        let sinceMidnight = t - floor(t / 86400) * 86400
        return Game.goldenStarts.contains { sinceMidnight >= $0 && sinceMidnight < $0 + Game.goldenLength }
    }

    /// Выходные (сб, вс по UTC): пиньята прилетает вдвое чаще.
    public var isWeekend: Bool {
        // 1 января 1970 - четверг: день 2 - суббота, 3 - воскресенье
        let wd = now().utcDay % 7
        return wd == 2 || wd == 3
    }

    // MARK: - Задания дня

    /// Flip when the wheel / plinko screens ship.
    public static var miniGamesLive = false

    static let questTargets: [Quest.Kind: [Int]] = [
        .merge: [30, 50, 80], .order: [3, 4, 6], .spawn: [40, 70, 100],
        .chest: [2, 3, 5], .visitor: [1, 1, 2], .play: [5, 10, 15]
    ]

    /// Новые 3 задания каждый день UTC. Сложность растет с уровнем.
    func refreshQuests() {
        let today = now().utcDay
        guard state.questDay != today else { return }
        // r12 (psychologist, retention): one missed day no longer burns the streak; it breaks only when the
        // last chest was claimed three or more days ago
        if state.questDay != Int.min, !(state.questClaimedAt.map { $0.utcDay >= today - 2 } ?? false) {
            state.questStreak = 0
        }
        state.questDay = today
        state.questChestClaimed = false
        // mini-games are not in the app yet: a "play" task could never be finished and would break the streak
        var kinds = Quest.Kind.allCases.filter { k in k != .play || (Game.miniGamesLive && state.level >= MiniGames.minLevel) }
        kinds.shuffle(using: &rng)
        let level = min(2, state.level / 8)
        state.quests = kinds.prefix(3).map { Quest(kind: $0, target: Game.questTargets[$0]![level]) }
    }

    func progressQuest(_ kind: Quest.Kind, _ n: Int) {
        refreshQuests()
        for i in state.quests.indices where state.quests[i].kind == kind && !state.quests[i].done {
            state.quests[i].progress += n
            if state.quests[i].done { events.append(.questDone(kind)) }
        }
    }

    public var canClaimQuestChest: Bool {
        !state.questChestClaimed && state.quests.count == 3
            && (state.questClaimedAt.map { now().timeIntervalSince($0) >= 4 * 3600 } ?? true)
            && state.quests.allSatisfy { $0.done || ($0.kind == .play && !Game.miniGamesLive) }
    }

    /// Сундук за три задания: растет с серией дней (до 7).
    @discardableResult
    public func claimQuestChest() -> Bool {
        events = []
        refreshQuests()
        guard canClaimQuestChest else { return false }
        state.questChestClaimed = true
        state.questClaimedAt = now()
        state.questStreak += 1
        let s = min(7, state.questStreak)
        state.gems += 3 + s * 2
        addEnergy(30 + s * 5)
        addBrushes(3 + s, capped: false)
        if s >= 3 { placeOrPend(.chest(.energy, s >= 7 ? 1 : 0)) }
        if s == 7 { placeOrPend(.gift(3)) }
        givePack(s >= 5 ? .silver : .copper)
        return true
    }
}
