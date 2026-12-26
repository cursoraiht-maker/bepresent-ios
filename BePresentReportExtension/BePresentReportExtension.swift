import DeviceActivity
import SwiftUI
import ManagedSettings

@main
struct BePresentReportExtension: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TotalActivityReport { activityReport in
            TotalActivityView(report: activityReport)
        }
    }
}

struct ActivityReportData {
    let totalDuration: TimeInterval
    let totalPickups: Int
    let topApps: [AppUsageItem]
}

struct AppUsageItem: Identifiable {
    let id: String
    let name: String
    let duration: TimeInterval
    let pickups: Int
}

struct TotalActivityReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .init("TotalActivity")
    let content: (ActivityReportData) -> TotalActivityView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> ActivityReportData {
        var totalDuration: TimeInterval = 0
        var totalPickups = 0
        var appMap: [String: (duration: TimeInterval, pickups: Int)] = [:]

        for await activityData in data {
            for await segment in activityData.activitySegments {
                totalDuration += segment.totalActivityDuration
                totalPickups += segment.totalPickupsWithoutApplicationActivity

                for await categoryActivity in segment.categories {
                    for await appActivity in categoryActivity.applications {
                        let name = appActivity.application.localizedDisplayName ?? "App"
                        let existing = appMap[name] ?? (0, 0)
                        appMap[name] = (
                            existing.duration + appActivity.totalActivityDuration,
                            existing.pickups + appActivity.numberOfPickups
                        )
                    }
                }
            }
        }

        let sortedApps = appMap
            .map { AppUsageItem(id: $0.key, name: $0.key, duration: $0.value.duration, pickups: $0.value.pickups) }
            .sorted { $0.duration > $1.duration }

        return ActivityReportData(
            totalDuration: totalDuration,
            totalPickups: totalPickups,
            topApps: Array(sortedApps.prefix(10))
        )
    }
}

struct TotalActivityView: View {
    let report: ActivityReportData

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Real Screen Time (Today)")
                        .font(.headline)
                    Text(formatDuration(report.totalDuration))
                        .font(.title2.bold())
                        .foregroundStyle(.indigo)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Pickups")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(report.totalPickups)")
                        .font(.title3.bold())
                }
            }

            if report.topApps.isEmpty {
                Text("No app activity recorded yet today.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Divider()
                ForEach(report.topApps.prefix(5)) { app in
                    HStack {
                        Text(app.name)
                            .font(.subheadline)
                        Spacer()
                        Text("\(app.pickups) pickups")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(formatDuration(app.duration))
                            .font(.subheadline.bold())
                            .frame(width: 60, alignment: .trailing)
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let totalMinutes = Int(seconds / 60)
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        }
        return "\(mins)m"
    }
}
