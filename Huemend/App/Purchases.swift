//
//  Purchases.swift
//  StoreKit 2: loads the products, buys, grants verified transactions through the core
//  (each transaction id is granted once), finishes unverified ones without granting.
//

import Foundation
import StoreKit
import HueCore

@MainActor
final class Purchases: ObservableObject {
    static let shared = Purchases()
    static let prefix = "com.dawnwell.huemend."
    static let ids = ["starter", "rescue", "chapter_push", "level_push", "piggy",
                      "gems_1", "gems_2", "gems_3", "gems_4", "gems_5", "gems_6",
                      "race_push", "brushes_s", "brushes_l", "joker", "pack_diamond", "album_bundle", "ladder_1", "ladder_2", "ladder_3", "one_plus", "winter_pass"]
    /// Shown until the store answers (and in screenshot tests).
    static let fallback: [String: String] = [
        "starter": "$1.99", "rescue": "$0.99", "chapter_push": "$1.99", "level_push": "$0.99", "piggy": "$2.99",
        "gems_1": "$0.99", "gems_2": "$4.99", "gems_3": "$9.99", "gems_4": "$19.99", "gems_5": "$49.99", "gems_6": "$99.99",
        "race_push": "$1.99", "brushes_s": "$0.99", "brushes_l": "$4.99", "joker": "$1.99", "pack_diamond": "$4.99", "album_bundle": "$9.99", "ladder_1": "$0.99", "ladder_2": "$1.99", "ladder_3": "$4.99", "one_plus": "$2.99", "winter_pass": "$4.99"
    ]

    @Published private(set) var products: [String: Product] = [:]
    @Published private(set) var busy: String?
    private var updates: Task<Void, Never>?

    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await r in Transaction.updates { await self?.handle(r) }
        }
        Task { [weak self] in
            await self?.load()
            for await r in Transaction.unfinished { await self?.handle(r) }
        }
    }

    func load() async {
        guard let ps = try? await Product.products(for: Self.ids.map { Self.prefix + $0 }) else { return }
        var m: [String: Product] = [:]
        for p in ps { m[String(p.id.dropFirst(Self.prefix.count))] = p }
        products = m
    }

    func price(_ id: String) -> String { products[id]?.displayPrice ?? Self.fallback[id] ?? "" }

    /// The price as a number, for honest "more per coin" ribbons (store price; the fallback in tests).
    func amount(_ id: String) -> Double? {
        if let p = products[id] { return NSDecimalNumber(decimal: p.price).doubleValue }
        return Self.fallback[id].flatMap { Double($0.dropFirst()) }
    }

    /// How many percent more gems per unit of money a pack gives than the smallest one (0 when unknown).
    func extraValue(_ id: String, gems: Int, baseId: String, baseGems: Int) -> Int {
        guard let a = amount(id), let b = amount(baseId), a > 0, b > 0, baseGems > 0 else { return 0 }
        let more = (Double(gems) / a) / (Double(baseGems) / b) - 1
        return max(0, Int((more * 100).rounded(.down)))
    }

    func buy(_ id: String) {
        guard busy == nil else { return }
        guard let p = products[id] else {
            Sound.play(.fail)
            GameStore.shared.showToast("shop.unavailable")
            Task { await load() }
            return
        }
        busy = id
        Task {
            defer { busy = nil }
            do {
                switch try await p.purchase() {
                case .success(let v): await handle(v)
                case .pending: GameStore.shared.showToast("shop.pending")
                default: break   // the player cancelled: no message
                }
            } catch {
                Sound.play(.fail)
                GameStore.shared.showToast("shop.failed")
            }
        }
    }

    /// Restore: re-syncs with the App Store; anything unfinished is granted once through `handle`.
    func restore() {
        Task {
            try? await AppStore.sync()
            var any = false
            for await r in Transaction.currentEntitlements { any = true; await handle(r) }
            for await r in Transaction.unfinished { any = true; await handle(r) }
            GameStore.shared.showToast(any ? "shop.restored" : "shop.nothingToRestore")
        }
    }

    private func handle(_ r: VerificationResult<Transaction>) async {
        switch r {
        case .verified(let t):
            let id = String(t.productID.dropFirst(Self.prefix.count))
            if t.revocationDate == nil {
                GameStore.shared.grant(id, transaction: String(t.id))
            }
            await t.finish()
        case .unverified(let t, _):
            await t.finish()
        }
    }
}
