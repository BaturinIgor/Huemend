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
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { Art.prewarm(Art.eventArt) }
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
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
                        Sound.playMusic()
                        UNUserNotificationCenter.current().setBadgeCount(0)
                    }
                }
        }
    }
}
