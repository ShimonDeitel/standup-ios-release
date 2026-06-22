import SwiftUI
import SwiftData

// MARK: - SwiftData Models

@Model
final class StandupEntry {
    var id: UUID
    var date: Date
    var didYesterday: String
    var doingToday: String
    var blockers: String

    init(id: UUID = UUID(), date: Date = Date(), didYesterday: String, doingToday: String, blockers: String) {
        self.id = id
        self.date = date
        self.didYesterday = didYesterday
        self.doingToday = doingToday
        self.blockers = blockers
    }
}

@Model
final class StreakRecord {
    var current: Int
    var best: Int
    var lastDate: Date?

    init(current: Int = 0, best: Int = 0, lastDate: Date? = nil) {
        self.current = current
        self.best = best
        self.lastDate = lastDate
    }
}

@Model
final class AppSetting {
    var promptHour: Int
    var weekendsOff: Bool

    init(promptHour: Int = 9, weekendsOff: Bool = true) {
        self.promptHour = promptHour
        self.weekendsOff = weekendsOff
    }
}

// MARK: - AppModel

@MainActor
final class AppModel: ObservableObject {
    let container: ModelContainer
    weak var store: Store?

    @Published private(set) var entries: [StandupEntry] = []
    @Published private(set) var streak: StreakRecord = StreakRecord()
    @Published private(set) var setting: AppSetting = AppSetting()
    @Published private(set) var todayEntry: StandupEntry? = nil

    init(container: ModelContainer) {
        self.container = container
        reload()
    }

    static func makeContainer() -> ModelContainer {
        let schema = Schema([StandupEntry.self, StreakRecord.self, AppSetting.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: [fallback])
        }
    }

    func reload() {
        let context = container.mainContext
        // Load entries sorted by date descending
        let entriesDesc = FetchDescriptor<StandupEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        entries = (try? context.fetch(entriesDesc)) ?? []

        // Load or create streak
        let streakDesc = FetchDescriptor<StreakRecord>()
        if let existing = try? context.fetch(streakDesc), let first = existing.first {
            streak = first
        } else {
            let newStreak = StreakRecord()
            context.insert(newStreak)
            try? context.save()
            streak = newStreak
        }

        // Load or create setting
        let settingDesc = FetchDescriptor<AppSetting>()
        if let existing = try? context.fetch(settingDesc), let first = existing.first {
            setting = first
        } else {
            let newSetting = AppSetting()
            context.insert(newSetting)
            try? context.save()
            setting = newSetting
        }

        // Find today's entry
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        todayEntry = entries.first { calendar.startOfDay(for: $0.date) == today }

        // Recalculate streak
        recalculateStreak()
    }

    func refresh() { reload() }

    // MARK: - Standup Logic

    func saveEntry(didYesterday: String, doingToday: String, blockers: String) {
        let context = container.mainContext
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        if let existing = todayEntry {
            existing.didYesterday = didYesterday
            existing.doingToday = doingToday
            existing.blockers = blockers
            existing.date = Date()
        } else {
            let entry = StandupEntry(
                date: Date(),
                didYesterday: didYesterday,
                doingToday: doingToday,
                blockers: blockers
            )
            context.insert(entry)
        }
        try? context.save()
        reload()
    }

    func deleteEntry(_ entry: StandupEntry) {
        let context = container.mainContext
        context.delete(entry)
        try? context.save()
        reload()
    }

    func updateSetting(promptHour: Int? = nil, weekendsOff: Bool? = nil) {
        if let h = promptHour { setting.promptHour = h }
        if let w = weekendsOff { setting.weekendsOff = w }
        try? container.mainContext.save()
        // Reschedule reminder
        Reminders.schedule(hour: setting.promptHour, minute: 0)
    }

    func deleteAllData() {
        let context = container.mainContext
        for e in entries { context.delete(e) }
        context.delete(streak)
        context.delete(setting)
        try? context.save()
        reload()
    }

    // MARK: - Streak Calculation

    private func recalculateStreak() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        // Get all distinct standup days sorted descending
        var days: [Date] = entries.map { calendar.startOfDay(for: $0.date) }
        days = Array(Set(days)).sorted(by: >)

        guard !days.isEmpty else {
            streak.current = 0
            try? container.mainContext.save()
            return
        }

        // Build current streak from today or yesterday
        let mostRecent = days[0]
        let diff = calendar.dateComponents([.day], from: mostRecent, to: today).day ?? 0

        // If most recent entry is not today or yesterday, streak is broken
        if diff > 1 {
            streak.current = 0
            try? container.mainContext.save()
            return
        }

        var count = 1
        for i in 1..<days.count {
            let prev = days[i]
            let curr = days[i - 1]
            let dayDiff = calendar.dateComponents([.day], from: prev, to: curr).day ?? 0
            let expected: Int
            if setting.weekendsOff {
                // allow skipping weekends
                expected = workdayGap(from: prev, to: curr, calendar: calendar)
            } else {
                expected = dayDiff
            }
            if expected == 1 {
                count += 1
            } else {
                break
            }
        }

        streak.current = count
        if count > streak.best { streak.best = count }
        streak.lastDate = days[0]
        try? container.mainContext.save()
    }

    private func workdayGap(from: Date, to: Date, calendar: Calendar) -> Int {
        // Returns 1 if 'from' is friday and 'to' is monday (weekend skip OK)
        let dayDiff = calendar.dateComponents([.day], from: from, to: to).day ?? 0
        if dayDiff == 1 { return 1 }
        // Friday to Monday = 3 calendar days = 1 workday gap
        let fromWeekday = calendar.component(.weekday, from: from) // 1=Sun, 6=Fri, 7=Sat
        if dayDiff == 3 && fromWeekday == 6 { return 1 } // Fri -> Mon
        if dayDiff == 2 && fromWeekday == 6 { return 1 } // Fri -> Sun... edge: treat as contiguous
        return dayDiff
    }

    // MARK: - Insights Helpers (Pro)

    var recentEntries: [StandupEntry] { Array(entries.prefix(30)) }

    var topBlockers: [String] {
        let all = entries.compactMap { $0.blockers.isEmpty ? nil : $0.blockers }
        return Array(all.prefix(5))
    }

    func weeklyRecap(for week: Date = Date()) -> (did: [String], blockers: [String]) {
        let calendar = Calendar.current
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: week)?.start else { return ([], []) }
        let weekEntries = entries.filter { $0.date >= weekStart && $0.date < week }
        let did = weekEntries.map { $0.didYesterday }.filter { !$0.isEmpty }
        let blocked = weekEntries.map { $0.blockers }.filter { !$0.isEmpty }
        return (did, blocked)
    }
}
