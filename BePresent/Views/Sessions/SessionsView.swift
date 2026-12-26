import SwiftUI
#if canImport(FamilyControls)
import FamilyControls
#endif

struct SessionsView: View {
    @EnvironmentObject var store: BePresentStore
    @EnvironmentObject var screenTimeManager: ScreenTimeManager

    @State private var sessionTitle = ""
    @State private var selectedMode: SessionMode = .normal
    @State private var selectedDuration = 30
    @State private var showActivityPicker = false

    private let durations = [15, 30, 45, 60, 90, 120]

    var body: some View {
        NavigationStack {
            Form {
                Section("New Session") {
                    TextField("Session Title (e.g. Deep Study)", text: $sessionTitle)

                    Picker("Mode", selection: $selectedMode) {
                        ForEach(SessionMode.allCases) { mode in
                            Label(mode.rawValue, systemImage: mode.icon).tag(mode)
                        }
                    }

                    Text(selectedMode.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Picker("Duration", selection: $selectedDuration) {
                        ForEach(durations, id: \.self) { mins in
                            Text("\(mins) minutes").tag(mins)
                        }
                    }

                    Button {
                        store.startSession(
                            title: sessionTitle,
                            mode: selectedMode,
                            durationMinutes: selectedDuration,
                            screenTimeManager: screenTimeManager
                        )
                        sessionTitle = ""
                    } label: {
                        Label("Start \(selectedMode.rawValue) Session", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                            .font(.headline)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(selectedMode == .beastMode ? .orange : .indigo)
                    .disabled(store.activeSession != nil)
                }

                Section("Hourly Limit (e.g. 5 min / hour)") {
                    Stepper("Limit: \(screenTimeManager.hourlyLimitMinutes) min/hour", value: $screenTimeManager.hourlyLimitMinutes, in: 1...55, step: 1)
                    Toggle("Auto-Block Every Hour", isOn: Binding(
                        get: { screenTimeManager.isHourlyLimitActive },
                        set: { enabled in
                            if enabled {
                                screenTimeManager.startHourlyLimitMonitoring(minutesPerHour: screenTimeManager.hourlyLimitMinutes)
                            } else {
                                screenTimeManager.stopHourlyLimitMonitoring()
                            }
                        }
                    ))
                    Text("Select Facebook & Instagram below, then enable this. iOS will lock them after \(screenTimeManager.hourlyLimitMinutes) min each hour and unlock at the next hour.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        if screenTimeManager.isBlockingActive {
                            screenTimeManager.stopBlocking()
                        } else {
                            screenTimeManager.startBlocking()
                        }
                    } label: {
                        Text(screenTimeManager.isBlockingActive ? "Unlock Selected Apps Now" : "Test Block Selected Apps Now")
                            .font(.subheadline.bold())
                    }
                    .tint(screenTimeManager.isBlockingActive ? .green : .red)
                }

                Section("Daily Social Media Limit (Real-Time)") {
                    Stepper("Limit: \(screenTimeManager.dailyLimitMinutes) min/day", value: $screenTimeManager.dailyLimitMinutes, in: 5...240, step: 5)
                    Toggle("Auto-Block After Limit", isOn: Binding(
                        get: { screenTimeManager.isDailyLimitActive },
                        set: { enabled in
                            if enabled {
                                screenTimeManager.startDailyLimitMonitoring(minutes: screenTimeManager.dailyLimitMinutes)
                            } else {
                                screenTimeManager.stopDailyLimitMonitoring()
                            }
                        }
                    ))
                    Text("When enabled on a real iPhone, iOS automatically locks your selected apps once you reach \(screenTimeManager.dailyLimitMinutes) minutes of daily use.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Blocked Apps & Categories") {
                    #if canImport(FamilyControls)
                    Button {
                        showActivityPicker = true
                    } label: {
                        Label("Choose Apps via Apple Screen Time", systemImage: "hourglass")
                    }
                    .familyActivityPicker(isPresented: $showActivityPicker, selection: $screenTimeManager.activitySelection)
                    #endif

                    ForEach($store.appPresets) { $preset in
                        Toggle(isOn: $preset.isEnabled) {
                            Label {
                                VStack(alignment: .leading) {
                                    Text(preset.name)
                                    Text(preset.apps.joined(separator: ", "))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            } icon: {
                                Image(systemName: preset.icon)
                                    .foregroundStyle(.indigo)
                            }
                        }
                    }
                }

                Section("Scheduled Blocks") {
                    ForEach($store.scheduledBlocks) { $block in
                        Toggle(isOn: $block.isEnabled) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(block.name)
                                        .font(.subheadline.bold())
                                    if block.isBeastMode {
                                        Text("BEAST")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.orange.opacity(0.2))
                                            .foregroundStyle(.orange)
                                            .clipShape(Capsule())
                                    }
                                }
                                Text(String(format: "%02d:%02d – %02d:%02d", block.startHour, block.startMinute, block.endHour, block.endMinute))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Sessions & Blocking")
        }
    }
}
