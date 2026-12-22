import UserNotifications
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
#if canImport(UserMessagingPlatform)
import UserMessagingPlatform
#endif
#if canImport(FirebaseAnalytics)
import FirebaseAnalytics
#endif
import AppTrackingTransparency

/// Funnel events (Firebase Analytics). No personal data, only game numbers.
enum Track {
    static func log(_ name: String, _ params: [String: Any] = [:]) {
        #if canImport(FirebaseAnalytics)
        guard Boot.firebaseOn else { return }
        Analytics.logEvent(name, parameters: params.isEmpty ? nil : params)
        #endif
    }
}

/// GDPR consent (Google UMP, shown only where required) before any ad request,
/// and the ATT prompt once, after the tutorial, never at first launch.
enum Consent {
    @MainActor static func gatherThenStartAds() {
        #if canImport(UserMessagingPlatform)
        ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) { _ in
            Task { @MainActor in
                if ConsentInformation.shared.consentStatus == .required, let vc = Ads.topVC() {
                    ConsentForm.loadAndPresentIfRequired(from: vc) { _ in
                        Task { @MainActor in
                            Track.log("consent_result", ["status": ConsentInformation.shared.consentStatus == .obtained ? "obtained" : "other"])
                            if ConsentInformation.shared.canRequestAds { Ads.shared.start() }
                        }
                    }
                } else if ConsentInformation.shared.canRequestAds {
                    Ads.shared.start()
                }
            }
        }
        // Returning players with consent already given: start at once.
        if ConsentInformation.shared.canRequestAds { Ads.shared.start() }
        #else
        Ads.shared.start()
        #endif
    }

    static var privacyOptionsRequired: Bool {
        #if canImport(UserMessagingPlatform)
        return ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        #else
        return false
        #endif
    }

    @MainActor static func presentPrivacyOptions() {
        #if canImport(UserMessagingPlatform)
        guard let vc = Ads.topVC() else { return }
        ConsentForm.presentPrivacyOptionsForm(from: vc) { _ in }
        #endif
    }

    /// Once, after the tutorial, while the app is active.
    @MainActor static func askTrackingOnce() {
        let key = "attAsked"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else {
            UserDefaults.standard.set(true, forKey: key); return
        }
        guard UIApplication.shared.applicationState == .active else { return }
        UserDefaults.standard.set(true, forKey: key)
        Track.log("att_prompt")
        ATTrackingManager.requestTrackingAuthorization { s in
            Track.log("att_result", ["status": s == .authorized ? "authorized" : "denied"])
        }
    }
}

/// Local reminders: energy full, and "the valley misses you" after 1 and 3 days away.
/// Permission is asked once, at level 3 (a happy moment), never on first launch.
enum Notifs {
    static func askOnce() {
        let key = "notifAsked"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
            Track.log("notif_result", ["granted": ok ? 1 : 0])
        }
    }

    /// Called when the app goes to the background: replaces all pending reminders.
    @MainActor static func schedule(_ game: Game) {
        // computed now, while the game state is at hand; the async settings check must not race a suspend
        var items: [(String, String, TimeInterval)] = []
        if let next = game.nextEnergyIn {
            let left = Double(game.energyCap - game.state.energy - 1) * game.regenInterval + next
            if left > 20 * 60 { items.append(("energy", L10n.t("notif.energy"), left)) }
        }
        // daily chest not claimed yet: a nudge at 20:00 local time today
        if !game.state.questChestClaimed, !game.state.quests.isEmpty,
           let eight = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: Date()),
           eight.timeIntervalSinceNow > 30 * 60 {
            items.append(("streak", L10n.t("notif.streak"), eight.timeIntervalSinceNow))
        }
        // r5 retention: the free 1+1 copy, the marathon's last hour, boxes that open at the next level
        // round 14: the evening golden hour (20:00 local), once, if the race is on
        if game.state.race != nil, game.goldenIn > 10 * 60, game.state.questChestClaimed || game.state.quests.isEmpty,
           let eight = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: Date()) {
            let t = eight.timeIntervalSinceNow > 10 * 60 ? eight.timeIntervalSinceNow : eight.timeIntervalSinceNow + 86400
            items.append(("golden", L10n.t("notif.golden"), t))
        }
        if game.onePlusWaiting {
            let tomorrow = (Double(Date().utcDay + 1) * 86400) - Date().timeIntervalSince1970 + 9 * 3600
            items.append(("oneplus", L10n.t("notif.oneplus"), tomorrow))
        }
        if game.state.level >= Game.calendarLevel {
            // the next daily gift: the first 10:00 local time once a new (UTC) gift day has begun
            let unlock = Date(timeIntervalSince1970: Double(max(Date().utcDay, game.state.calendarDay) + 1) * 86400)
            var c = Calendar.current.dateComponents([.year, .month, .day], from: unlock); c.hour = 10
            var at = Calendar.current.date(from: c) ?? unlock
            if at < unlock { at = at.addingTimeInterval(86400) }
            let t = at.timeIntervalSinceNow
            if t > 10 * 60 { items.append(("calendar", L10n.t("notif.calendar"), t)) }
        }
        if game.isMarathon, game.marathonNext != nil, let end = game.state.marathonEnds {
            let t = end.timeIntervalSinceNow - 3600
            if t > 10 * 60 { items.append(("marathon", L10n.t("notif.marathon"), t)) }
        }
        // «Зимние огни»: the start (Dec 26, 10:00) and two days before the end (Jan 10, 10:00)
        if game.state.level >= Winter.minLevel {
            let cal = Calendar.current
            let y = cal.component(.year, from: Date()), m = cal.component(.month, from: Date())
            let startYear = m == 1 ? y - 1 : y
            if let start = cal.date(from: DateComponents(year: startYear, month: 12, day: 26, hour: 10)),
               start.timeIntervalSinceNow > 10 * 60, start.timeIntervalSinceNow < 7 * 86400 {
                items.append(("winter_start", L10n.t("notif.winter"), start.timeIntervalSinceNow))
            }
            if game.isWinter, let last = cal.date(from: DateComponents(year: startYear + 1, month: 1, day: 10, hour: 10)),
               last.timeIntervalSinceNow > 10 * 60 {
                items.append(("winter_end", L10n.t("notif.winter.end"), last.timeIntervalSinceNow))
            }
        }
        items.append(("back1", L10n.t("notif.back"), 24 * 3600))
        items.append(("back3", L10n.t("notif.back3"), 72 * 3600))
        let app = UIApplication.shared
        var task: UIBackgroundTaskIdentifier = .invalid
        task = app.beginBackgroundTask { app.endBackgroundTask(task) }
        let c = UNUserNotificationCenter.current()
        c.getNotificationSettings { st in
            defer { DispatchQueue.main.async { app.endBackgroundTask(task) } }
            guard st.authorizationStatus == .authorized || st.authorizationStatus == .provisional else { return }
            c.removeAllPendingNotificationRequests()
            for (id, body, after) in items { add(c, id, body, after: after) }
        }
    }

    private static func add(_ c: UNUserNotificationCenter, _ id: String, _ body: String, after: TimeInterval) {
        let n = UNMutableNotificationContent()
        n.title = "Huemend"
        n.body = body
        n.sound = .default
        let req = UNNotificationRequest(identifier: id, content: n,
                                        trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(60, after), repeats: false))
        c.add(req)
    }
}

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

    /// Fresh install (no local save): bring back the cloud copy if it is further along.
    /// The anonymous uid lives in the keychain, so it survives a reinstall on the same device.
    func pullIfFresh(_ done: @escaping @MainActor (GameState) -> Void) {
        #if canImport(FirebaseAuth) && canImport(FirebaseFirestore)
        guard Boot.firebaseOn, let uid = Auth.auth().currentUser?.uid else { return }
        Task { @MainActor in
            guard let snap = try? await Firestore.firestore().collection("players").document(uid).getDocument(),
                  let blob = snap.data()?["save"] as? String,
                  let data = Data(base64Encoded: blob),
                  let state = try? GameState.decoded(data) else { return }
            done(state)
        }
        #endif
    }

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
