import SwiftUI
#if canImport(DeviceActivity)
import DeviceActivity
#endif

struct ProfileView: View {
    @EnvironmentObject var store: BePresentStore
    @EnvironmentObject var screenTimeManager: ScreenTimeManager

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        Text(store.userEmoji)
                            .font(.system(size: 40))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(store.userName)
                                .font(.title3.bold())
                            Text("Level \(store.level) • \(store.totalXP) XP")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            ProgressView(value: Double(store.xpIntoCurrentLevel), total: 250)
                                .tint(.indigo)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section("Apple Screen Time Integration") {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(screenTimeManager.authorizationStatusText)
                            .foregroundStyle(screenTimeManager.isAuthorized ? .green : .orange)
                    }

                    if !screenTimeManager.isAuthorized {
                        Button("Authorize Screen Time") {
                            Task {
                                await screenTimeManager.requestAuthorization()
                            }
                        }
                    }
                }

                Section("Daily Goals") {
                    Stepper("Present Goal: \(store.dailyPresentGoalMinutes)m", value: $store.dailyPresentGoalMinutes, in: 30...480, step: 15)
                    Stepper("Screen Time Limit: \(store.dailyScreenTimeLimitMinutes)m", value: $store.dailyScreenTimeLimitMinutes, in: 30...480, step: 15)
                }

                Section("Real App Usage Breakdown (Today)") {
                    #if canImport(DeviceActivity) && !targetEnvironment(simulator)
                    DeviceActivityReport(
                        DeviceActivityReport.Context("TotalActivity"),
                        filter: DeviceActivityFilter(
                            segment: .daily(
                                during: Calendar.current.dateInterval(of: .day, for: Date()) ?? DateInterval(start: Date(), duration: 86400)
                            )
                        )
                    )
                    .frame(height: 280)
                    #else
                    Text("Live iOS Screen Time breakdown appears here on a physical iPhone.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    #endif
                }
            }
            .navigationTitle("Profile & Insights")
        }
    }
}
