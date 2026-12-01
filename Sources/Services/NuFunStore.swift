import Foundation
import SwiftUI

/// One unlockable badge shown in the "Thú cưng & Huy hiệu" panel.
public struct NuAchievement: Identifiable, Equatable {
    public let id: String
    public let title: String
    public let achievementDescription: String
    public let icon: String

    public init(id: String, title: String, achievementDescription: String, icon: String) {
        self.id = id
        self.title = title
        self.achievementDescription = achievementDescription
        self.icon = icon
    }
}

/// How the coding pet feels, derived from the most recent activity day.
public enum NuPetMood: Equatable {
    case happy
    case normal
    case sleepy
}

/// Gamification store for Nu IDE: a coding pet that gains XP whenever the
/// user saves / runs / pushes / deploys, plus unlockable achievement badges.
///
/// All state is persisted in UserDefaults (no files, no dependencies).
/// XP curve: level = totalXP / 200 + 1, so each level needs 200 XP.
/// Event values: save +2 (throttled to once per 5 seconds), run +5,
/// commit+push +30, deploy +50. Push and deploy also bump `confettiTrigger`,
/// which the root view observes to fire the confetti overlay.
public final class NuFunStore: ObservableObject {
    public static let shared = NuFunStore()

    @Published public private(set) var totalXP: Int = 0
    @Published public private(set) var saveCount: Int = 0
    @Published public private(set) var deployCount: Int = 0
    @Published public private(set) var pushCount: Int = 0
    @Published public private(set) var runCount: Int = 0
    @Published public private(set) var unlockedAchievementIDs: Set<String> = []
    @Published public private(set) var confettiTrigger: Int = 0

    /// yyyy-MM-dd day strings (local time) with at least one recorded event.
    private var activeDayStrings: Set<String> = []
    private var lastActivityDate: Date? = nil
    /// In-memory throttle so rapid repeated saves count at most once per 5s.
    private var lastCountedSaveAt: Date? = nil

    private enum Keys {
        static let totalXP = "nufun.totalXP"
        static let saveCount = "nufun.saveCount"
        static let deployCount = "nufun.deployCount"
        static let pushCount = "nufun.pushCount"
        static let runCount = "nufun.runCount"
        static let activeDays = "nufun.activeDays"
        static let lastActivity = "nufun.lastActivityTimestamp"
        static let unlocked = "nufun.unlockedAchievements"
    }

    public init() {
        let defaults = UserDefaults.standard
        totalXP = defaults.integer(forKey: Keys.totalXP)
        saveCount = defaults.integer(forKey: Keys.saveCount)
        deployCount = defaults.integer(forKey: Keys.deployCount)
        pushCount = defaults.integer(forKey: Keys.pushCount)
        runCount = defaults.integer(forKey: Keys.runCount)
        activeDayStrings = Set(defaults.stringArray(forKey: Keys.activeDays) ?? [])
        unlockedAchievementIDs = Set(defaults.stringArray(forKey: Keys.unlocked) ?? [])
        let stamp = defaults.double(forKey: Keys.lastActivity)
        lastActivityDate = stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
    }

    // MARK: - Derived pet state

    public var petLevel: Int {
        totalXP / 200 + 1
    }

    /// XP collected inside the current level (0..<200).
    public var xpIntoCurrentLevel: Int {
        totalXP % 200
    }

    /// 0.0 ... 1.0 progress towards the next level.
    public var levelProgress: Double {
        Double(xpIntoCurrentLevel) / 200.0
    }

    public var petMood: NuPetMood {
        guard let last = lastActivityDate else { return .sleepy }
        let calendar = Calendar.current
        if calendar.isDateInToday(last) { return .happy }
        if calendar.isDateInYesterday(last) { return .normal }
        return .sleepy
    }

    /// Consecutive active days ending today (or yesterday if today is not
    /// active yet, so the streak does not look broken in the morning).
    public var currentStreak: Int {
        let calendar = Calendar.current
        var cursor = Date()
        if !activeDayStrings.contains(Self.dayString(for: cursor)) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  activeDayStrings.contains(Self.dayString(for: yesterday)) else {
                return 0
            }
            cursor = yesterday
        }
        var streak = 0
        while activeDayStrings.contains(Self.dayString(for: cursor)) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    // MARK: - Achievements

    public static let allAchievements: [NuAchievement] = [
        NuAchievement(
            id: "firstDeploy",
            title: "Lần deploy đầu tiên",
            achievementDescription: "Đẩy project lên VPS & chạy thành công lần đầu.",
            icon: "paperplane.circle.fill"
        ),
        NuAchievement(
            id: "firstPush",
            title: "Đẩy code lên mây",
            achievementDescription: "Commit + Push thành công lần đầu.",
            icon: "icloud.and.arrow.up.fill"
        ),
        NuAchievement(
            id: "saves100",
            title: "Chăm chỉ",
            achievementDescription: "Lưu file 100 lần.",
            icon: "doc.badge.gearshape.fill"
        ),
        NuAchievement(
            id: "nightOwl",
            title: "Cú đêm",
            achievementDescription: "Lưu file, chạy code, push hoặc deploy trong khoảng 0h–5h sáng.",
            icon: "moon.stars.fill"
        ),
        NuAchievement(
            id: "streak3",
            title: "Chuỗi 3 ngày",
            achievementDescription: "Code 3 ngày liên tiếp.",
            icon: "flame.fill"
        ),
        NuAchievement(
            id: "streak7",
            title: "Chuỗi 7 ngày",
            achievementDescription: "Code 7 ngày liên tiếp.",
            icon: "flame.circle.fill"
        ),
        NuAchievement(
            id: "petLevel5",
            title: "Bạn thân",
            achievementDescription: "Nu đạt cấp 5.",
            icon: "heart.circle.fill"
        ),
        NuAchievement(
            id: "deploys10",
            title: "Chuyên gia deploy",
            achievementDescription: "Deploy lên VPS 10 lần.",
            icon: "server.rack"
        )
    ]

    public func isUnlocked(_ achievement: NuAchievement) -> Bool {
        unlockedAchievementIDs.contains(achievement.id)
    }

    // MARK: - Recording events

    public func recordSave() {
        runOnMain {
            let now = Date()
            if let last = self.lastCountedSaveAt, now.timeIntervalSince(last) < 5 {
                return
            }
            self.lastCountedSaveAt = now
            self.saveCount += 1
            self.recordActivity(xp: 2, at: now)
        }
    }

    public func recordRun() {
        runOnMain {
            self.runCount += 1
            self.recordActivity(xp: 5, at: Date())
        }
    }

    public func recordPush() {
        runOnMain {
            self.pushCount += 1
            self.recordActivity(xp: 30, at: Date())
            self.confettiTrigger += 1
        }
    }

    public func recordDeploy() {
        runOnMain {
            self.deployCount += 1
            self.recordActivity(xp: 50, at: Date())
            self.confettiTrigger += 1
        }
    }

    // MARK: - Internals

    private func recordActivity(xp: Int, at date: Date) {
        totalXP += xp
        lastActivityDate = date
        activeDayStrings.insert(Self.dayString(for: date))
        evaluateAchievements(at: date)
        persist()
    }

    private func evaluateAchievements(at date: Date) {
        let hour = Calendar.current.component(.hour, from: date)
        if deployCount >= 1 { unlock("firstDeploy") }
        if pushCount >= 1 { unlock("firstPush") }
        if saveCount >= 100 { unlock("saves100") }
        if hour >= 0 && hour < 5 { unlock("nightOwl") }
        let streak = currentStreak
        if streak >= 3 { unlock("streak3") }
        if streak >= 7 { unlock("streak7") }
        if petLevel >= 5 { unlock("petLevel5") }
        if deployCount >= 10 { unlock("deploys10") }
    }

    private func unlock(_ id: String) {
        unlockedAchievementIDs.insert(id)
    }

    private func persist() {
        let defaults = UserDefaults.standard
        defaults.set(totalXP, forKey: Keys.totalXP)
        defaults.set(saveCount, forKey: Keys.saveCount)
        defaults.set(deployCount, forKey: Keys.deployCount)
        defaults.set(pushCount, forKey: Keys.pushCount)
        defaults.set(runCount, forKey: Keys.runCount)
        defaults.set(Array(activeDayStrings), forKey: Keys.activeDays)
        defaults.set(Array(unlockedAchievementIDs), forKey: Keys.unlocked)
        if let last = lastActivityDate {
            defaults.set(last.timeIntervalSince1970, forKey: Keys.lastActivity)
        }
    }

    private func runOnMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }

    private static func dayString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
