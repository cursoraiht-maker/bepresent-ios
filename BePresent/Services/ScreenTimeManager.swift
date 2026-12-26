import Foundation
import SwiftUI
#if canImport(FamilyControls)
import FamilyControls
import ManagedSettings
import DeviceActivity
#endif

@MainActor
final class ScreenTimeManager: ObservableObject {
    @Published var isAuthorized: Bool = false
    @Published var authorizationStatusText: String = "Not Requested"
    @Published var isBlockingActive: Bool = false
    @Published var isSimulatorMode: Bool = false
    @Published var isDailyLimitActive: Bool = false
    @Published var dailyLimitMinutes: Int = 30
    @Published var isHourlyLimitActive: Bool = UserDefaults.standard.object(forKey: "bp_isHourlyLimitActive") as? Bool ?? true {
        didSet { UserDefaults.standard.set(isHourlyLimitActive, forKey: "bp_isHourlyLimitActive") }
    }
    @Published var hourlyLimitMinutes: Int = 5

    private let appGroupID = "group.com.bepresent.clone.app"
    private let selectionKey = "BePresent.FamilyActivitySelection"

    #if canImport(FamilyControls)
    @Published var activitySelection = FamilyActivitySelection() {
        didSet {
            saveSelection()
        }
    }
    private lazy var store = ManagedSettingsStore()
    private lazy var activityCenter = DeviceActivityCenter()
    #endif

    var hasSelectedApps: Bool {
        #if canImport(FamilyControls)
        return !activitySelection.applicationTokens.isEmpty || !activitySelection.categoryTokens.isEmpty
        #else
        return false
        #endif
    }

    init() {
        #if targetEnvironment(simulator)
        self.isSimulatorMode = true
        self.isAuthorized = true
        self.authorizationStatusText = "Simulator Demo Mode"
        #else
        loadSelection()
        checkAuthorizationStatus()
        #endif
    }

    func checkAuthorizationStatus() {
        #if canImport(FamilyControls) && !targetEnvironment(simulator)
        switch AuthorizationCenter.shared.authorizationStatus {
        case .approved:
            isAuthorized = true
            authorizationStatusText = "Authorized"
        case .denied:
            isAuthorized = false
            authorizationStatusText = "Denied"
        case .notDetermined:
            isAuthorized = false
            authorizationStatusText = "Not Determined"
        @unknown default:
            isAuthorized = false
            authorizationStatusText = "Unknown"
        }
        #endif
    }

    func requestAuthorization() async {
        #if targetEnvironment(simulator)
        isSimulatorMode = true
        isAuthorized = true
        authorizationStatusText = "Simulator Demo Mode"
        #elseif canImport(FamilyControls)
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            checkAuthorizationStatus()
        } catch {
            authorizationStatusText = "Error: \(error.localizedDescription)"
            isAuthorized = false
        }
        #endif
    }

    func startBlocking() {
        isBlockingActive = true
        #if canImport(FamilyControls) && !targetEnvironment(simulator)
        let applications = activitySelection.applicationTokens
        let categories = activitySelection.categoryTokens
        store.shield.applications = applications.isEmpty ? nil : applications
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
        #endif
    }

    func stopBlocking() {
        isBlockingActive = false
        #if canImport(FamilyControls) && !targetEnvironment(simulator)
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        if isHourlyLimitActive {
            startHourlyLimitMonitoring(minutesPerHour: hourlyLimitMinutes)
        }
        #endif
    }

    func startDailyLimitMonitoring(minutes: Int) {
        dailyLimitMinutes = minutes
        isDailyLimitActive = true
        #if canImport(FamilyControls) && !targetEnvironment(simulator)
        saveSelection()
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )
        let event = DeviceActivityEvent(
            applications: activitySelection.applicationTokens,
            categories: activitySelection.categoryTokens,
            threshold: DateComponents(minute: minutes)
        )
        let activityName = DeviceActivityName("dailyLimit")
        let eventName = DeviceActivityEvent.Name("dailyLimitReached")
        do {
            try activityCenter.startMonitoring(activityName, during: schedule, events: [eventName: event])
        } catch {
            print("Failed to start DeviceActivity monitoring: \(error)")
        }
        #endif
    }

    func stopDailyLimitMonitoring() {
        isDailyLimitActive = false
        #if canImport(FamilyControls) && !targetEnvironment(simulator)
        activityCenter.stopMonitoring([DeviceActivityName("dailyLimit")])
        stopBlocking()
        #endif
    }

    func startHourlyLimitMonitoring(minutesPerHour: Int = 5) {
        hourlyLimitMinutes = minutesPerHour
        isHourlyLimitActive = true
        #if canImport(FamilyControls) && !targetEnvironment(simulator)
        saveSelection()
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0, second: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59, second: 59),
            repeats: true
        )
        let event = DeviceActivityEvent(
            applications: activitySelection.applicationTokens,
            categories: activitySelection.categoryTokens,
            threshold: DateComponents(minute: minutesPerHour)
        )
        let activityName = DeviceActivityName("hourlyLimit")
        let eventName = DeviceActivityEvent.Name("hourlyLimitReached")
        try? activityCenter.startMonitoring(activityName, during: schedule, events: [eventName: event])
        #endif
    }

    func stopHourlyLimitMonitoring() {
        isHourlyLimitActive = false
        #if canImport(FamilyControls) && !targetEnvironment(simulator)
        activityCenter.stopMonitoring([DeviceActivityName("hourlyLimit")])
        stopBlocking()
        #endif
    }

    #if canImport(FamilyControls)
    private func saveSelection() {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = try? JSONEncoder().encode(activitySelection) else { return }
        defaults.set(data, forKey: selectionKey)
    }

    private func loadSelection() {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = defaults.data(forKey: selectionKey),
              let saved = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else { return }
        activitySelection = saved
    }
    #endif
}
