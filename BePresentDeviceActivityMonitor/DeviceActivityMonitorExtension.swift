import DeviceActivity
import ManagedSettings
import FamilyControls
import Foundation

class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    private let store = ManagedSettingsStore()
    private let appGroupID = "group.com.bepresent.clone.app"
    private let selectionKey = "BePresent.FamilyActivitySelection"

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        if activity.rawValue == "scheduledBlock" {
            applyShield()
        }
        // Do NOT auto-unlock on hourlyLimit; user must tap Unlock in the app
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        UserDefaults(suiteName: appGroupID)?.removeObject(forKey: "BePresent.ActiveSessionEndTime")
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        // Automatically lock selected social media apps once the daily or hourly usage threshold is reached
        if event.rawValue == "dailyLimitReached" || event.rawValue == "hourlyLimitReached" {
            applyShield()
            startAutoCooldown(minutes: 15)
        }
    }

    private func startAutoCooldown(minutes: Int) {
        let now = Date()
        let end = now.addingTimeInterval(TimeInterval(minutes * 60))
        UserDefaults(suiteName: appGroupID)?.set(end.timeIntervalSince1970, forKey: "BePresent.ActiveSessionEndTime")

        let cal = Calendar.current
        let startComps = cal.dateComponents([.hour, .minute, .second], from: now)
        let endComps = cal.dateComponents([.hour, .minute, .second], from: end)
        let schedule = DeviceActivitySchedule(intervalStart: startComps, intervalEnd: endComps, repeats: false)
        try? DeviceActivityCenter().startMonitoring(DeviceActivityName("autoCooldownUnlock"), during: schedule)
    }

    private func applyShield() {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = defaults.data(forKey: selectionKey),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            return
        }

        let apps = selection.applicationTokens
        let categories = selection.categoryTokens
        store.shield.applications = apps.isEmpty ? nil : apps
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
    }
}
