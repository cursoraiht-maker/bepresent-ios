import Foundation
import SwiftUI

enum SessionMode: String, Codable, CaseIterable, Identifiable {
    case normal = "Present"
    case beastMode = "Beast Mode"
    case group = "Group"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .normal: return "sparkles"
        case .beastMode: return "flame.fill"
        case .group: return "person.3.fill"
        }
    }

    var description: String {
        switch self {
        case .normal: return "Flexible app blocking with mindful reminders."
        case .beastMode: return "Strict lock. Cannot be cancelled until timer ends."
        case .group: return "Stay present together with friends."
        }
    }

    var pointsMultiplier: Double {
        switch self {
        case .normal: return 1.0
        case .beastMode: return 2.0
        case .group: return 1.5
        }
    }
}

struct PresentSession: Identifiable, Codable {
    let id: UUID
    var title: String
    var mode: SessionMode
    var durationMinutes: Int
    var startTime: Date
    var endTime: Date
    var isCompleted: Bool
    var pointsEarned: Int
    var blockedCategories: [String]
}

struct BlockedAppPreset: Identifiable, Codable {
    let id: UUID
    var name: String
    var icon: String
    var apps: [String]
    var isEnabled: Bool
}

struct ScheduledBlock: Identifiable, Codable {
    let id: UUID
    var name: String
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var daysOfWeek: [Int] // 1 = Sun ... 7 = Sat
    var isEnabled: Bool
    var isBeastMode: Bool
}

struct Quest: Identifiable, Codable {
    let id: UUID
    var title: String
    var subtitle: String
    var icon: String
    var targetValue: Int
    var currentValue: Int
    var rewardPoints: Int
    var isClaimed: Bool

    var progress: Double {
        guard targetValue > 0 else { return 0 }
        return min(1.0, Double(currentValue) / Double(targetValue))
    }

    var isCompleted: Bool {
        currentValue >= targetValue
    }
}

struct Badge: Identifiable, Codable {
    let id: UUID
    var title: String
    var description: String
    var icon: String
    var isUnlocked: Bool
    var unlockedDate: Date?
}

struct LeaderboardEntry: Identifiable, Codable {
    let id: UUID
    var name: String
    var avatarEmoji: String
    var weeklyPresentMinutes: Int
    var streakDays: Int
    var level: Int
    var isCurrentUser: Bool
}

struct GroupSessionParticipant: Identifiable, Codable {
    let id: UUID
    var name: String
    var avatarEmoji: String
    var isReady: Bool
}

struct GroupSessionRoom: Identifiable, Codable {
    let id: UUID
    var code: String
    var title: String
    var hostName: String
    var durationMinutes: Int
    var participants: [GroupSessionParticipant]
    var isActive: Bool
}

struct RewardItem: Identifiable, Codable {
    let id: UUID
    var title: String
    var partner: String
    var description: String
    var costPoints: Int
    var icon: String
    var category: String
    var accentHex: String
}

struct RedeemedReward: Identifiable, Codable {
    let id: UUID
    var rewardTitle: String
    var partner: String
    var code: String
    var redeemedAt: Date
}

struct ScreenTimeAppStat: Identifiable, Codable {
    let id: UUID
    var appName: String
    var category: String
    var minutesToday: Int
    var pickupsToday: Int
    var icon: String
}
