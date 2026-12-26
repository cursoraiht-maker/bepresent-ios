import SwiftUI

struct SocialView: View {
    @EnvironmentObject var store: BePresentStore
    @EnvironmentObject var screenTimeManager: ScreenTimeManager

    @State private var selectedSegment = 0
    @State private var showCreateRoom = false
    @State private var newRoomTitle = ""
    @State private var newRoomDuration = 45

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Social", selection: $selectedSegment) {
                    Text("Group Sessions").tag(0)
                    Text("Leaderboard").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()

                if selectedSegment == 0 {
                    groupSessionsList
                } else {
                    leaderboardList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Social")
            .toolbar {
                if selectedSegment == 0 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showCreateRoom = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                        }
                    }
                }
            }
            .sheet(isPresented: $showCreateRoom) {
                NavigationStack {
                    Form {
                        TextField("Room Title (e.g. Study Sprint)", text: $newRoomTitle)
                        Picker("Duration", selection: $newRoomDuration) {
                            ForEach([25, 45, 60, 90], id: \.self) { mins in
                                Text("\(mins) minutes").tag(mins)
                            }
                        }
                    }
                    .navigationTitle("New Group Session")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showCreateRoom = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Create") {
                                _ = store.createGroupRoom(title: newRoomTitle, durationMinutes: newRoomDuration)
                                newRoomTitle = ""
                                showCreateRoom = false
                            }
                        }
                    }
                }
            }
        }
    }

    private var groupSessionsList: some View {
        List {
            ForEach(store.groupRooms) { room in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(room.title)
                                .font(.headline)
                            Text("Host: \(room.hostName) • Code: \(room.code)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(room.durationMinutes)m")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.indigo.opacity(0.15))
                            .foregroundStyle(.indigo)
                            .clipShape(Capsule())
                    }

                    HStack {
                        ForEach(room.participants) { p in
                            HStack(spacing: 4) {
                                Text(p.avatarEmoji)
                                Text(p.name)
                                    .font(.caption)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .clipShape(Capsule())
                        }
                    }

                    Button {
                        store.joinGroupRoom(room)
                        store.startSession(
                            title: room.title,
                            mode: .group,
                            durationMinutes: room.durationMinutes,
                            screenTimeManager: screenTimeManager
                        )
                    } label: {
                        Text("Join & Start Session")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                    .disabled(store.activeSession != nil)
                }
                .padding(.vertical, 6)
            }
        }
    }

    private var leaderboardList: some View {
        List {
            ForEach(Array(store.leaderboard.enumerated()), id: \.element.id) { index, entry in
                HStack(spacing: 14) {
                    Text("#\(index + 1)")
                        .font(.headline)
                        .foregroundStyle(index == 0 ? .orange : .secondary)
                        .frame(width: 32)

                    Text(entry.avatarEmoji)
                        .font(.title2)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(entry.name)
                                .font(.headline)
                            if entry.isCurrentUser {
                                Text("YOU")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.indigo.opacity(0.2))
                                    .foregroundStyle(.indigo)
                                    .clipShape(Capsule())
                            }
                        }
                        Text("Level \(entry.level) • \(entry.streakDays)d streak")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text("\(entry.weeklyPresentMinutes)m")
                        .font(.subheadline.bold())
                        .foregroundStyle(.indigo)
                }
                .padding(.vertical, 4)
            }
        }
    }
}
