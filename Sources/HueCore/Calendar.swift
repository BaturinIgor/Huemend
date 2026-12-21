import Foundation

/// Daily gift calendar (market analysis, «календарь входа»): 7 days, one gift a day, bigger every day,
/// day 7 is the big one. Cozy rule: a missed day never resets it, the next visit simply takes the next day.
public extension Game {
    static let calendarLevel = 2
    static let calendarDays = 7

    static func calendarRewards(day: Int) -> [OrderReward] {
        switch day % calendarDays {
        case 0: return [.energy(30)]
        case 1: return [.chest(.coins, 0), .gems(5)]
        case 2: return [.energy(50), .gift(1)]
        case 3: return [.chest(.energy, 1), .gems(10)]
        case 4: return [.gift(2), .brushes(5)]
        case 5: return [.chest(.gems, 0), .energy(80)]
        default: return [.chest(.gems, 1), .rainbow, .pack(.silver), .treasurePack]
        }
    }

    /// Today's gift is waiting.
    var calendarReady: Bool {
        state.level >= Game.calendarLevel && now().utcDay > state.calendarDay
    }

    /// Index of the next gift in the 7-day row (0...6).
    var calendarIndex: Int { state.calendarStep % Game.calendarDays }

    @discardableResult
    func claimCalendar() -> Bool {
        events = []
        guard calendarReady else { return false }
        for r in Game.calendarRewards(day: calendarIndex) { pay(r, mult: 1) }
        state.calendarDay = now().utcDay
        state.calendarStep += 1
        return true
    }
}
