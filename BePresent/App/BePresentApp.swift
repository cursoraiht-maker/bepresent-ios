import SwiftUI

@main
struct BePresentApp: App {
    @StateObject private var store = BePresentStore()
    @StateObject private var screenTimeManager = ScreenTimeManager()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TabView {
                HomeView()
                    .tabItem {
                        Label("Home", systemImage: "sparkles")
                    }

                SessionsView()
                    .tabItem {
                        Label("Sessions", systemImage: "hourglass")
                    }

                SocialView()
                    .tabItem {
                        Label("Social", systemImage: "person.3.fill")
                    }

                RewardsView()
                    .tabItem {
                        Label("Rewards", systemImage: "gift.fill")
                    }

                ProfileView()
                    .tabItem {
                        Label("Profile", systemImage: "person.crop.circle.fill")
                    }
            }
            .tint(.indigo)
            .environmentObject(store)
            .environmentObject(screenTimeManager)
            .onAppear {
                store.requestNotificationPermission()
                store.syncAutoCooldownIfNeeded(screenTimeManager: screenTimeManager)
                if screenTimeManager.isHourlyLimitActive && screenTimeManager.hasSelectedApps {
                    screenTimeManager.startHourlyLimitMonitoring(minutesPerHour: screenTimeManager.hourlyLimitMinutes)
                }
                Task {
                    if !screenTimeManager.isAuthorized {
                        await screenTimeManager.requestAuthorization()
                    }
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    store.syncAutoCooldownIfNeeded(screenTimeManager: screenTimeManager)
                if screenTimeManager.isHourlyLimitActive && screenTimeManager.hasSelectedApps {
                    screenTimeManager.startHourlyLimitMonitoring(minutesPerHour: screenTimeManager.hourlyLimitMinutes)
                }
                }
            }
        }
    }
}
