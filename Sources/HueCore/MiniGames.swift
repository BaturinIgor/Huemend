import Foundation

/// Мини-игра недели. Все три платятся одной валютой - кистями, вехи общие.
public enum MiniGame: String, Codable, CaseIterable {
    /// Тропа Плюм: кубики, 24 клетки по кругу.
    case trail
    /// Колесо красок: сектора с шансами, джекпот 0,1%.
    case wheel
    /// Краскопад: капля падает сквозь 10 рядов гвоздиков в одну из 11 лунок.
    case drip
}

public enum MiniGames {
    /// Ставки ×1/×2/×3/×5: тратят столько же кистей и умножают награду.
    public static let bets = [1, 2]
    /// Unlocks are staggered so each event gets its own moment: mini-game 5, race 6, album 7.
    public static let minLevel = 5
    public static let albumLevel = 8
    /// Кисти капают сами до потолка, покупки поднимают выше.
    public static let brushCap = 50
    /// После стольких игр без джекпота (колесо, краскопад) следующая дает джекпот.
    public static let jackpotPity = 1000
    public static let jackpotEnergy = 1000

    public static let firstMilestones = [5, 10, 25, 50, 100, 250, 500, 1000]

    /// Порог вехи n (с 0): 5, 10, 25, 50, 100, 250, 500, 1000, дальше каждые 100.
    public static func milestone(_ n: Int) -> Int {
        n < firstMilestones.count ? firstMilestones[n] : 1000 + (n - firstMilestones.count + 1) * 100
    }

    /// Награда вехи n: растет до 1000, дальше ровная, каждая 5-я после 1000 с декором.
    public static func milestoneReward(_ n: Int) -> (energy: Int, gems: Int, giftTier: Int?, pack: PackKind?, decor: Bool) {
        if n < firstMilestones.count {
            return (energy: 30 + n * 40, gems: 3 + n * 4, giftTier: n >= 3 ? min(3, n / 2) : nil,
                    pack: n >= 4 ? (n >= 7 ? .diamond : .gold) : .copper, decor: n == firstMilestones.count - 1)
        }
        let k = n - firstMilestones.count + 1
        return (energy: 200, gems: 25, giftTier: 2, pack: k % 5 == 0 ? .diamond : .silver, decor: k % 5 == 0)
    }

    /// Мини-игра недели: по кругу тропа, колесо, краскопад (неделя = день UTC / 7).
    /// Screenshot tests show each game in turn.
    public static var forced: MiniGame?

    public static func game(at date: Date) -> MiniGame {
        if let forced { return forced }
        let week = date.utcDay / 7
        return MiniGame.allCases[((week % 3) + 3) % 3]
    }
}

extension Game {
    public var currentMiniGame: MiniGame { MiniGames.game(at: now()) }

    /// Кисти капают сами, но не выше потолка (покупка может поднять выше).
    func addBrushes(_ n: Int, capped: Bool = true) {
        guard n > 0 else { return }
        if capped {
            guard state.brushes < MiniGames.brushCap else { return }
            state.brushes = min(MiniGames.brushCap, state.brushes + n)
        } else {
            state.brushes += n
        }
    }

    /// Списывает ставку, если эта игра идет на этой неделе и кистей хватает.
    func payForPlay(_ game: MiniGame, bet: Int) -> Bool {
        guard currentMiniGame == game, MiniGames.bets.contains(bet), state.brushes >= bet else { return false }
        state.brushes -= bet
        return true
    }

    /// После любой игры: общий счетчик, вехи, задание дня.
    func recordPlay(bet: Int) {
        state.playsTotal += bet
        while state.playsTotal >= MiniGames.milestone(state.playMilestones) {
            let n = state.playMilestones
            state.playMilestones += 1
            let r = MiniGames.milestoneReward(n)
            addEnergy(r.energy)
            state.gems += r.gems
            if let t = r.giftTier { placeOrPend(.gift(t)) }
            if let p = r.pack { givePack(p) }
            if n >= 4 { placeOrPend(.rainbow) }
            if r.decor {
                let id = "decor_play_\(n)"
                if !state.purchased.contains(id) { state.purchased.append(id) }
            }
            events.append(.playMilestone(n, threshold: MiniGames.milestone(n)))
        }
        progressQuest(.play, 1)
    }

    /// Джекпот колеса и краскопада: 5000 энергии, алмазный конверт, золотая карточка, скин.
    func grantJackpot(bet: Int) {
        state.playsSinceJackpot = 0
        // bets are capped at ×2 (r10), so the jackpot scales with the bet like every other prize
        addEnergy(MiniGames.jackpotEnergy * max(1, bet))
        givePack(.diamond, count: 1)
        refreshAlbum()
        if let gold = Album.allCards.filter({ $0.stars == 5 && cardCount($0.id) == 0 }).randomElement(using: &rng) {
            state.cards[gold.id] = 1
            checkAlbumRewards()
        }
        if !state.purchased.contains("skin_jackpot") { state.purchased.append("skin_jackpot"); state.equippedSkin = "jackpot" }
        events.append(.jackpot)
    }

    /// Обычные награды мини-игр, умноженные на ставку.
    func grantPrize(_ prize: Prize, bet: Int) {
        switch prize {
        case .coins(let n): state.coins += n * bet
        case .energy(let n): addEnergy(n * bet)
        case .gems(let n): state.gems += n * bet
        case .chest(let kind, let tier):
            // ставка поднимает ступень сундука, ×2 и ×5 дают два сундука
            let t = min(2, tier + (bet >= 3 ? 1 : 0))
            for _ in 0..<((bet == 2 || bet == 5) ? 2 : 1) { placeOrPend(.chest(kind, t)) }
        case .pack(let kind): givePack(kind, count: bet)
        case .gift(let tier):
            placeOrPend(.gift(min(3, tier + (bet >= 3 ? 1 : 0))))
            if bet == 5 { placeOrPend(.gift(min(3, tier + 1))) }
        case .brushes(let n): addBrushes(n * bet, capped: false)
        case .luck:
            let from = max(now(), state.luckyBoostUntil ?? .distantPast)
            state.luckyBoostUntil = from.addingTimeInterval(600 * Double(bet))
        case .jackpot: grantJackpot(bet: bet)
        }
    }
}

/// Награда клетки тропы, сектора колеса или лунки краскопада.
public enum Prize: Equatable {
    case coins(Int)
    case energy(Int)
    case gems(Int)
    case chest(ChestKind, Int)
    case pack(PackKind)
    case gift(Int)
    case brushes(Int)
    /// Удача ×3 на 10 минут за каждую единицу ставки.
    case luck
    case jackpot
}
