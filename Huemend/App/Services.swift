//
//  Services.swift
//  Firebase (anonymous auth + Firestore save copy) and AdMob rewarded video.
//  Without GoogleService-Info.plist (CI screenshots, previews) both stay off and the game still runs.
//

import Foundation
import UIKit
import HueCore
#if canImport(FirebaseCore)
import FirebaseCore
#endif
#if canImport(FirebaseAuth)
import FirebaseAuth
#endif
#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

enum Boot {
    static func configureFirebase() {
        #if canImport(FirebaseCore)
        if FirebaseApp.app() == nil, Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            FirebaseApp.configure()
        }
        #endif
    }

    static var firebaseOn: Bool {
        #if canImport(FirebaseCore)
        return FirebaseApp.app() != nil
        #else
        return false
        #endif
    }
}

/// Progress copy in Firestore `players/{uid}`: the whole save (for alliances and restore later).
/// Written at most once a minute, after a change.
@MainActor
final class Cloud {
    static let shared = Cloud()
    private var lastWrite = Date.distantPast
    private var pending: GameState?
    private var scheduled = false

    func pushSoon(_ state: GameState) {
        guard Boot.firebaseOn else { return }
        pending = state
        guard !scheduled else { return }
        scheduled = true
        let wait = max(2, 60 - Date().timeIntervalSince(lastWrite))
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
            Task { @MainActor in self?.flush() }
        }
    }

    private func flush() {
        scheduled = false
        guard let state = pending else { return }
        pending = nil
        lastWrite = Date()
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        Task { @MainActor in
            do {
                let uid: String
                if let u = Auth.auth().currentUser { uid = u.uid } else { uid = try await Auth.auth().signInAnonymously().user.uid }
                let blob = try state.encoded().base64EncodedString()
                let data: [String: Any] = [
                    "level": state.level, "stars": state.stars, "coins": state.coins, "gems": state.gems,
                    "location": state.locationIndex, "orders": state.ordersTotal, "merges": state.mergesTotal,
                    "save": blob, "updated": FieldValue.serverTimestamp(), "app": "huemend"
                ]
                try await Firestore.firestore().collection("players").document(uid).setData(data, merge: true)
            } catch {
                print("[Cloud] write failed: \(error.localizedDescription)")
            }
        }
        #endif
    }
}

#if canImport(GoogleMobileAds)
final class AdProxy: NSObject, FullScreenContentDelegate {
    var onDismiss: (() -> Void)?
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) { onDismiss?() }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) { onDismiss?() }
}
#endif

/// Rewarded video only (no interstitials: cozy game, players choose to watch).
@MainActor
final class Ads: ObservableObject {
    static let shared = Ads()
    static let rewardedUnit = "ca-app-pub-9867750696429328/1571783025"
    @Published private(set) var ready = false
    private var started = false
    #if canImport(GoogleMobileAds)
    private var ad: RewardedAd?
    private let proxy = AdProxy()
    #endif

    func start() {
        guard !started else { return }
        started = true
        #if canImport(GoogleMobileAds)
        MobileAds.shared.start { [weak self] _ in Task { @MainActor in self?.load() } }
        #endif
    }

    func load() {
        #if canImport(GoogleMobileAds)
        guard ad == nil else { return }
        RewardedAd.load(with: Ads.rewardedUnit, request: Request()) { [weak self] ad, _ in
            Task { @MainActor in
                guard let self else { return }
                self.ad = ad
                self.ready = ad != nil
                if ad == nil { DispatchQueue.main.asyncAfter(deadline: .now() + 30) { self.load() } }
            }
        }
        #endif
    }

    func showRewarded(_ done: @escaping @MainActor (Bool) -> Void) {
        #if canImport(GoogleMobileAds)
        guard let ad, let vc = Ads.topVC() else { done(false); load(); return }
        var earned = false
        proxy.onDismiss = { [weak self] in
            Task { @MainActor in
                Sound.playMusic()
                done(earned)
                self?.load()
            }
        }
        ad.fullScreenContentDelegate = proxy
        self.ad = nil
        ready = false
        Sound.stopMusic()
        ad.present(from: vc) { earned = true }
        #else
        done(false)
        #endif
    }

    static func topVC() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap { $0.windows }.first { $0.isKeyWindow }?.rootViewController
        while let p = top?.presentedViewController { top = p }
        return top
    }
}
