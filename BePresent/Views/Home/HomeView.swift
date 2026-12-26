import SwiftUI
#if canImport(DeviceActivity)
import DeviceActivity
#endif

struct HomeView: View {
    @EnvironmentObject var store: BePresentStore
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    @State private var showBreathingSheet = false
    @State private var showBeastAlert = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerCard
                    if let session = store.activeSession {
                        activeSessionCard(session)
                    } else {
                        quickStartCard
                    }
                    hourlyLimitCard
                    dailyProgressCard
                    screenTimeSummaryCard
                    mindfulPauseCard
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("BePresent")
            .sheet(isPresented: $showBreathingSheet) {
                MindfulBreathingView()
            }
            .alert("Beast Mode Active", isPresented: $showBeastAlert) {
                Button("Stay Present", role: .cancel) {}
            } message: {
                Text("Beast Mode cannot be cancelled early. Stay strong until the timer finishes!")
            }
        }
    }

    private var headerCard: some View {
        HStack(spacing: 16) {
            Text(store.userEmoji)
                .font(.system(size: 36))
                .frame(width: 56, height: 56)
                .background(Color.indigo.opacity(0.15))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text("Hey, \(store.userName)")
                    .font(.headline)
                Text("Level \(store.level) • \(store.totalXP) XP")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 12) {
                Label("\(store.currentStreak)", systemImage: "flame.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.15))
                    .clipShape(Capsule())

                Label("\(store.presentPoints)", systemImage: "sparkles")
                    .font(.subheadline.bold())
                    .foregroundStyle(.indigo)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.indigo.opacity(0.15))
                    .clipShape(Capsule())
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func activeSessionCard(_ session: PresentSession) -> some View {
        VStack(spacing: 14) {
            HStack {
                Label(session.mode.rawValue, systemImage: session.mode.icon)
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(session.mode == .beastMode ? Color.red.opacity(0.2) : Color.indigo.opacity(0.2))
                    .foregroundStyle(session.mode == .beastMode ? .red : .indigo)
                    .clipShape(Capsule())

                Spacer()

                Text("Blocking Active")
                    .font(.caption.bold())
                    .foregroundStyle(.green)
            }

            Text(session.title)
                .font(.title3.bold())

            Text(formatSeconds(store.remainingSeconds))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()

            HStack(spacing: 12) {
                Button {
                    if !store.cancelActiveSession(screenTimeManager: screenTimeManager) {
                        showBeastAlert = true
                    }
                } label: {
                    Text(session.mode == .beastMode ? "Locked (Beast Mode)" : "End Early")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(session.mode == .beastMode ? Color.gray.opacity(0.2) : Color.red.opacity(0.15))
                        .foregroundStyle(session.mode == .beastMode ? Color.secondary : Color.red)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    store.completeActiveSession(screenTimeManager: screenTimeManager)
                } label: {
                    Text("Complete Now")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.indigo)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var quickStartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Start a Present Session")
                .font(.headline)

            HStack(spacing: 10) {
                ForEach([15, 30, 60], id: \.self) { mins in
                    Button {
                        store.startSession(title: "Quick Focus", mode: .normal, durationMinutes: mins, screenTimeManager: screenTimeManager)
                    } label: {
                        VStack(spacing: 4) {
                            Text("\(mins)m")
                                .font(.headline)
                            Text("Present")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.indigo.opacity(0.12))
                        .foregroundStyle(.indigo)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                Button {
                    store.startSession(title: "Beast Focus", mode: .beastMode, durationMinutes: 45, screenTimeManager: screenTimeManager)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.headline)
                        Text("Beast 45m")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.orange.opacity(0.15))
                    .foregroundStyle(.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var hourlyLimitCard: some View {
        HStack(spacing: 14) {
            Image(systemName: screenTimeManager.isHourlyLimitActive ? "hourglass.bottomhalf.filled" : "hourglass")
                .font(.title2)
                .foregroundStyle(screenTimeManager.isHourlyLimitActive ? .orange : .indigo)
                .frame(width: 44, height: 44)
                .background((screenTimeManager.isHourlyLimitActive ? Color.orange : Color.indigo).opacity(0.15))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text("Hourly Limit: \(screenTimeManager.hourlyLimitMinutes)m / hr")
                    .font(.headline)
                Text(
                    !screenTimeManager.hasSelectedApps
                    ? "No apps selected • Pick apps in Sessions"
                    : (screenTimeManager.isHourlyLimitActive ? "Active • Blocking selected apps after \(screenTimeManager.hourlyLimitMinutes)m" : "Tap to enable 5m/hr social limit")
                )
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { screenTimeManager.isHourlyLimitActive },
                set: { enabled in
                    if enabled {
                        screenTimeManager.startHourlyLimitMonitoring(minutesPerHour: screenTimeManager.hourlyLimitMinutes)
                    } else {
                        screenTimeManager.stopHourlyLimitMonitoring()
                    }
                }
            ))
            .labelsHidden()
            .tint(.indigo)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var dailyProgressCard: some View {
        HStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Color.indigo.opacity(0.15), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: store.dailyGoalProgress)
                    .stroke(Color.indigo, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text("\(Int(store.dailyGoalProgress * 100))%")
                        .font(.title3.bold())
                    Text("Goal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 90, height: 90)

            VStack(alignment: .leading, spacing: 6) {
                Text("Daily Present Goal")
                    .font(.headline)
                Text("\(store.todayPresentMinutes) / \(store.dailyPresentGoalMinutes) min offline")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Keep going to extend your \(store.currentStreak)-day streak!")
                    .font(.caption)
                    .foregroundStyle(.indigo)
            }
            Spacer()
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var screenTimeSummaryCard: some View {
        Group {
            #if canImport(DeviceActivity) && !targetEnvironment(simulator)
            DeviceActivityReport(
                DeviceActivityReport.Context("TotalActivity"),
                filter: DeviceActivityFilter(
                    segment: .daily(
                        during: Calendar.current.dateInterval(of: .day, for: Date()) ?? DateInterval(start: Date(), duration: 86400)
                    )
                )
            )
            .frame(height: 260)
            #else
            VStack(alignment: .leading, spacing: 8) {
                Text("Real Screen Time")
                    .font(.headline)
                Text("Live iOS Screen Time data appears here on a physical iPhone.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            #endif
        }
    }

    private var mindfulPauseCard: some View {
        Button {
            showBreathingSheet = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "wind")
                    .font(.title2)
                    .foregroundStyle(.teal)
                    .frame(width: 44, height: 44)
                    .background(Color.teal.opacity(0.15))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text("Mindful Pause")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("Take a 30-second breathing break before scrolling")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }

    private func formatSeconds(_ total: Int) -> String {
        let mins = total / 60
        let secs = total % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}

struct StatPill: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.bold())
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct MindfulBreathingView: View {
    @Environment(\.dismiss) var dismiss
    @State private var scale: CGFloat = 0.7
    @State private var phaseText = "Breathe In..."

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color.teal.opacity(0.2))
                        .frame(width: 220, height: 220)
                        .scaleEffect(scale)
                    Circle()
                        .fill(Color.teal.opacity(0.4))
                        .frame(width: 150, height: 150)
                        .scaleEffect(scale)
                    Text(phaseText)
                        .font(.title3.bold())
                        .foregroundStyle(.teal)
                }
                .onAppear {
                    withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                        scale = 1.15
                    }
                }

                Text("Ask yourself: Do I really need to open this app right now?")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer()
            }
            .navigationTitle("Mindful Pause")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
