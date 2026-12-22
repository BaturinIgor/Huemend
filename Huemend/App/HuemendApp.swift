//
//  HuemendApp.swift
//  Entry point: Firebase (when the plist is bundled), sounds, rewarded ads, save on background.
//

import SwiftUI
import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        Boot.configureFirebase()
        return true
    }
}

@main
struct HuemendApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var phase
    @StateObject private var store = GameStore.shared

    init() {
        Autoplay.prepare()
        // r6 perf: decode what the first board shows right away, off the main thread; event art later
        let board = GameStore.shared.state.cells.compactMap { $0.flatMap(Art.pieceName) }
        Art.prewarm(Array(Set(board)) + ["lock_box", "lock_ice", "order_bubble", "reward_chip", "order_check", "ic_energy", "ic_star", "ic_coin", "ic_gem"])
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { Art.prewarm(Art.eventArt) }
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
                // App Store In-App Event link (huemend://winter): opens the event window when it is on.
                .onOpenURL { url in
                    guard url.scheme == "huemend", url.host == "winter" else { return }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        if store.tutorial.isDone && store.game.isWinter { store.present(.winter) }
                    }
                }
                .onAppear {
                    Sound.setLocation(store.state.locationIndex)
                    Sound.start()
                    if !Autoplay.on { Consent.gatherThenStartAds() }
                    Purchases.shared.start()
                    Autoplay.start(store)
                }
                .onChange(of: phase) { p in
                    if p == .background { store.saveNow(); Notifs.schedule(store.game) }
                    if p == .active {
                        store.game.utcOffset = TimeInterval(TimeZone.current.secondsFromGMT())
                        Sound.playMusic()
                        UNUserNotificationCenter.current().setBadgeCount(0)
                    }
                }
        }
    }
}
