import Foundation
import SwiftUI
import Combine
import UserNotifications

@MainActor
final class BePresentStore: ObservableObject {
    // MARK: - User Stats & Gamification (Real Persisted State)
    @Published var userName: String = UserDefaults.standard.string(forKey: "bp_userName") ?? "You" {
        didSet { UserDefaults.standard.set(userName, forKey: "bp_userName") }
    }
    @Published var userEmoji: String = "🧘‍♂️"
    @Published var presentPoints: Int = UserDefaults.standard.integer(forKey: "bp_presentPoints") {
        didSet { UserDefaults.standard.set(presentPoints, forKey: "bp_presentPoints") }
    }
    @Published var totalXP: Int = UserDefaults.standard.integer(forKey: "bp_totalXP") {
        didSet { UserDefaults.standard.set(totalXP, forKey: "bp_totalXP") }
    }
    @Published var currentStreak: Int = UserDefaults.standard.integer(forKey: "bp_currentStreak") {
        didSet { UserDefaults.standard.set(currentStreak, forKey: "bp_currentStreak") }
    }
    @Published var longestStreak: Int = UserDefaults.standard.integer(forKey: "bp_longestStreak") {
        didSet { UserDefaults.standard.set(longestStreak, forKey: "bp_longestStreak") }
    }
    @Published var dailyPresentGoalMinutes: Int = 120
    @Published var todayPresentMinutes: Int = UserDefaults.standard.integer(forKey: "bp_todayPresentMinutes") {
        didSet { UserDefaults.standard.set(todayPresentMinutes, forKey: "bp_todayPresentMinutes") }
    }
    @Published var dailyScreenTimeLimitMinutes: Int = 150

    // MARK: - Active Session
    @Published var activeSession: PresentSession?
    @Published var remainingSeconds: Int = 0
    @Published var sessionHistory: [PresentSession] = []

    // MARK: - Blocking Presets & Schedules
    @Published var appPresets: [BlockedAppPreset] = [
        BlockedAppPreset(id: UUID(), name: "Social Media", icon: "bubble.left.and.bubble.right.fill", apps: ["Instagram", "TikTok", "X", "Threads"], isEnabled: true),
        BlockedAppPreset(id: UUID(), name: "Video & Streaming", icon: "play.tv.fill", apps: ["YouTube", "Netflix", "Twitch"], isEnabled: true),
        BlockedAppPreset(id: UUID(), name: "Games", icon: "gamecontroller.fill", apps: ["Clash Royale", "Brawl Stars"], isEnabled: false),
        BlockedAppPreset(id: UUID(), name: "News & Forums", icon: "newspaper.fill", apps: ["Reddit", "Hacker News"], isEnabled: false)
    ]

    @Published var scheduledBlocks: [ScheduledBlock] = [
        ScheduledBlock(id: UUID(), name: "Morning Routine", startHour: 7, startMinute: 0, endHour: 9, endMinute: 0, daysOfWeek: [2,3,4,5,6], isEnabled: true, isBeastMode: false),
        ScheduledBlock(id: UUID(), name: "Deep Work", startHour: 9, startMinute: 30, endHour: 12, endMinute: 30, daysOfWeek: [2,3,4,5,6], isEnabled: true, isBeastMode: true),
        ScheduledBlock(id: UUID(), name: "Wind Down", startHour: 22, startMinute: 0, endHour: 23, endMinute: 30, daysOfWeek: [1,2,3,4,5,6,7], isEnabled: false, isBeastMode: false)
    ]

    // MARK: - Quests & Badges
    @Published var quests: [Quest] = [
        Quest(id: UUID(), title: "First Step Today", subtitle: "Complete 30 min of Present time", icon: "sun.max.fill", targetValue: 30, currentValue: 30, rewardPoints: 50, isClaimed: false),
        Quest(id: UUID(), title: "Beast Mode Warrior", subtitle: "Finish 1 Beast Mode session", icon: "flame.fill", targetValue: 1, currentValue: 0, rewardPoints: 120, isClaimed: false),
        Quest(id: UUID(), title: "Better Together", subtitle: "Join or host a Group Session", icon: "person.3.fill", targetValue: 1, currentValue: 0, rewardPoints: 100, isClaimed: false),
        Quest(id: UUID(), title: "Digital Minimalist", subtitle: "Reach 120 min offline today", icon: "leaf.fill", targetValue: 120, currentValue: 65, rewardPoints: 150, isClaimed: false)
    ]

    @Published var badges: [Badge] = [
        Badge(id: UUID(), title: "First Focus", description: "Complete your first Present session", icon: "sparkles", isUnlocked: true, unlockedDate: Date().addingTimeInterval(-86400 * 5)),
        Badge(id: UUID(), title: "5-Day Streak", description: "Stay present for 5 consecutive days", icon: "flame.circle.fill", isUnlocked: true, unlockedDate: Date()),
        Badge(id: UUID(), title: "Beast Tamer", description: "Complete 5 Beast Mode sessions", icon: "bolt.shield.fill", isUnlocked: false, unlockedDate: nil),
        Badge(id: UUID(), title: "Social Anchor", description: "Host 3 Group Sessions", icon: "person.2.wave.2.fill", isUnlocked: false, unlockedDate: nil),
        Badge(id: UUID(), title: "Zen Master", description: "Accumulate 1,000 Present minutes", icon: "crown.fill", isUnlocked: false, unlockedDate: nil)
    ]

    // MARK: - Social & Leaderboard
    @Published var leaderboard: [LeaderboardEntry] = [
        LeaderboardEntry(
            id: UUID(),
            name: UserDefaults.standard.string(forKey: "bp_userName") ?? "You",
            avatarEmoji: "🧘‍♂️",
            weeklyPresentMinutes: UserDefaults.standard.integer(forKey: "bp_todayPresentMinutes"),
            streakDays: UserDefaults.standard.integer(forKey: "bp_currentStreak"),
            level: max(1, (UserDefaults.standard.integer(forKey: "bp_totalXP") / 250) + 1),
            isCurrentUser: true
        )
    ]

    @Published var groupRooms: [GroupSessionRoom] = []

    // MARK: - Rewards
    @Published var rewardsCatalog: [RewardItem] = [
        RewardItem(id: UUID(), title: "Plant 1 Real Tree", partner: "OneTreePlanted", description: "Turn your offline focus into a real tree planted.", costPoints: 300, icon: "tree.fill", category: "Impact", accentHex: "22C55E"),
        RewardItem(id: UUID(), title: "Specialty Coffee 50% Off", partner: "Local Roasters", description: "Enjoy an offline coffee break with a friend.", costPoints: 450, icon: "cup.and.saucer.fill", category: "Lifestyle", accentHex: "F59E0B"),
        RewardItem(id: UUID(), title: "1-Month Audiobook Pass", partner: "AudioRead", description: "Listen to any bestseller while walking.", costPoints: 800, icon: "headphones", category: "Learning", accentHex: "6366F1"),
        RewardItem(id: UUID(), title: "Midnight Aura Theme", partner: "BePresent", description: "Unlock exclusive Midnight Aura app theme.", costPoints: 200, icon: "paintpalette.fill", category: "In-App", accentHex: "A855F7")
    ]

    @Published var redeemedRewards: [RedeemedReward] = []

    private var timerCancellable: AnyCancellable?

    var level: Int {
        max(1, (totalXP / 250) + 1)
    }

    var xpIntoCurrentLevel: Int {
        totalXP % 250
    }

    var dailyGoalProgress: Double {
        guard dailyPresentGoalMinutes > 0 else { return 0 }
        return min(1.0, Double(todayPresentMinutes) / Double(dailyPresentGoalMinutes))
    }

    // MARK: - Session Control
    func startSession(title: String, mode: SessionMode, durationMinutes: Int, screenTimeManager: ScreenTimeManager) {
        let now = Date()
        let end = now.addingTimeInterval(TimeInterval(durationMinutes * 60))
        let enabledCategories = appPresets.filter { $0.isEnabled }.map { $0.name }
        let session = PresentSession(
            id: UUID(),
            title: title.isEmpty ? "\(mode.rawValue) Session" : title,
            mode: mode,
            durationMinutes: durationMinutes,
            startTime: now,
            endTime: end,
            isCompleted: false,
            pointsEarned: 0,
            blockedCategories: enabledCategories
        )

        activeSession = session
        remainingSeconds = durationMinutes * 60
        UserDefaults(suiteName: "group.com.bepresent.clone.app")?.set(end.timeIntervalSince1970, forKey: "BePresent.ActiveSessionEndTime")
        screenTimeManager.startBlocking()
        scheduleCompletionNotification(title: session.title, seconds: remainingSeconds)

        timerCancellable?.cancel()
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                if self.remainingSeconds > 0 {
                    self.remainingSeconds -= 1
                } else {
                    self.completeActiveSession(screenTimeManager: screenTimeManager)
                }
            }
    }

    func completeActiveSession(screenTimeManager: ScreenTimeManager) {
        timerCancellable?.cancel()
        screenTimeManager.stopBlocking()

        guard var session = activeSession else { return }
        session.isCompleted = true
        let basePoints = session.durationMinutes * 2
        let earned = Int(Double(basePoints) * session.mode.pointsMultiplier)
        session.pointsEarned = earned

        presentPoints += earned
        totalXP += earned * 2
        todayPresentMinutes += session.durationMinutes

        sessionHistory.insert(session, at: 0)
        activeSession = nil
        remainingSeconds = 0
        UserDefaults(suiteName: "group.com.bepresent.clone.app")?.removeObject(forKey: "BePresent.ActiveSessionEndTime")

        updateQuestsAndLeaderboard(completedSession: session)
    }

    func cancelActiveSession(screenTimeManager: ScreenTimeManager) -> Bool {
        guard let session = activeSession else { return true }
        if session.mode == .beastMode {
            return false // Beast Mode cannot be cancelled early
        }
        timerCancellable?.cancel()
        screenTimeManager.stopBlocking()
        activeSession = nil
        remainingSeconds = 0
        UserDefaults(suiteName: "group.com.bepresent.clone.app")?.removeObject(forKey: "BePresent.ActiveSessionEndTime")
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        return true
    }

    private func updateQuestsAndLeaderboard(completedSession: PresentSession) {
        for index in quests.indices {
            if quests[index].title == "First Step Today" || quests[index].title == "Digital Minimalist" {
                quests[index].currentValue += completedSession.durationMinutes
            } else if quests[index].title == "Beast Mode Warrior" && completedSession.mode == .beastMode {
                quests[index].currentValue += 1
            } else if quests[index].title == "Better Together" && completedSession.mode == .group {
                quests[index].currentValue += 1
            }
        }

        if let userIdx = leaderboard.firstIndex(where: { $0.isCurrentUser }) {
            leaderboard[userIdx].weeklyPresentMinutes += completedSession.durationMinutes
            leaderboard[userIdx].level = level
            leaderboard.sort { $0.weeklyPresentMinutes > $1.weeklyPresentMinutes }
        }
    }

    func claimQuest(_ quest: Quest) {
        guard let idx = quests.firstIndex(where: { $0.id == quest.id }),
              quests[idx].isCompleted,
              !quests[idx].isClaimed else { return }
        quests[idx].isClaimed = true
        presentPoints += quests[idx].rewardPoints
        totalXP += quests[idx].rewardPoints
    }

    func redeemReward(_ item: RewardItem) -> Bool {
        guard presentPoints >= item.costPoints else { return false }
        presentPoints -= item.costPoints
        let code = "BP-\(Int.random(in: 1000...9999))-\(item.partner.prefix(3).uppercased())"
        let redeemed = RedeemedReward(
            id: UUID(),
            rewardTitle: item.title,
            partner: item.partner,
            code: code,
            redeemedAt: Date()
        )
        redeemedRewards.insert(redeemed, at: 0)
        return true
    }

    func createGroupRoom(title: String, durationMinutes: Int) -> GroupSessionRoom {
        let code = "BP-\(Int.random(in: 100...999))"
        let room = GroupSessionRoom(
            id: UUID(),
            code: code,
            title: title.isEmpty ? "Focus Together" : title,
            hostName: userName,
            durationMinutes: durationMinutes,
            participants: [
                GroupSessionParticipant(id: UUID(), name: userName, avatarEmoji: userEmoji, isReady: true)
            ],
            isActive: false
        )
        groupRooms.insert(room, at: 0)
        return room
    }

    func joinGroupRoom(_ room: GroupSessionRoom) {
        guard let idx = groupRooms.firstIndex(where: { $0.id == room.id }) else { return }
        if !groupRooms[idx].participants.contains(where: { $0.name == userName }) {
            groupRooms[idx].participants.append(
                GroupSessionParticipant(id: UUID(), name: userName, avatarEmoji: userEmoji, isReady: true)
            )
        }
    }

    func syncAutoCooldownIfNeeded(screenTimeManager: ScreenTimeManager) {
        guard activeSession == nil else { return }
        let defaults = UserDefaults(suiteName: "group.com.bepresent.clone.app")
        let endTimestamp = defaults?.double(forKey: "BePresent.ActiveSessionEndTime") ?? 0
        let now = Date().timeIntervalSince1970
        guard endTimestamp > now else { return }

        let remaining = Int(endTimestamp - now)
        let mins = max(1, remaining / 60)
        activeSession = PresentSession(
            id: UUID(),
            title: "Auto Cooldown (15m)",
            mode: .beastMode,
            durationMinutes: mins,
            startTime: Date(),
            endTime: Date(timeIntervalSince1970: endTimestamp),
            isCompleted: false,
            pointsEarned: 0,
            blockedCategories: []
        )
        remainingSeconds = remaining
        screenTimeManager.isBlockingActive = true

        timerCancellable?.cancel()
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                if self.remainingSeconds > 0 {
                    self.remainingSeconds -= 1
                } else {
                    self.completeActiveSession(screenTimeManager: screenTimeManager)
                }
            }
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private func scheduleCompletionNotification(title: String, seconds: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Present Session Complete!"
        content.body = "You finished \"\(title)\" and earned Present Points."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(1, seconds)), repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
