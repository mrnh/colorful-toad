import Foundation

/// A habit's streak: how many due periods in a row it was done (a daily habit counts days, a
/// weekly one weeks). Counted from 0.41.0 on, when the habit is marked done; the app keeps no
/// older history.
struct HabitStreak: Codable, Equatable, Sendable {
    var count: Int
    /// Start (reset moment) of the last period that was counted; `.distantPast` for habits
    /// that never reset.
    var period: Date
    /// The streak before the last period was counted, so unmarking it takes one step back.
    var previousCount: Int = 0
    var previousPeriod: Date?
}

enum HabitStreaks {
    /// The start of the period that `date` lies in: the latest reset, or `.distantPast` if the
    /// habit never resets.
    static func period(of habit: HabitSnapshot, at date: Date, calendar: Calendar = .current) -> Date {
        HabitStatus.lastReset(before: date, recurrence: habit.recurrence, resetMinutes: habit.resetMinutes, calendar: calendar)
            ?? .distantPast
    }

    /// The period before the one starting at `period`, or `nil` if there is none.
    static func previousPeriod(of habit: HabitSnapshot, before period: Date, calendar: Calendar = .current) -> Date? {
        guard period != .distantPast else { return nil }
        return HabitStatus.lastReset(
            before: period.addingTimeInterval(-1), recurrence: habit.recurrence,
            resetMinutes: habit.resetMinutes, calendar: calendar
        )
    }

    /// The streak after the habit was marked done at `now`. `lastDone` is the previous "done"
    /// time: a habit done before streaks existed starts with that period counted.
    static func markedDone(
        _ streak: HabitStreak?, habit: HabitSnapshot, lastDone: Date?, now: Date, calendar: Calendar = .current
    ) -> HabitStreak {
        let current = period(of: habit, at: now, calendar: calendar)
        let previous = previousPeriod(of: habit, before: current, calendar: calendar)
        var streak = streak
        if streak == nil, let lastDone, let previous, period(of: habit, at: lastDone, calendar: calendar) == previous {
            streak = HabitStreak(count: 1, period: previous)
        }
        guard let streak else { return HabitStreak(count: 1, period: current) }
        if streak.period == current { return streak }
        let count = streak.period == previous ? streak.count + 1 : 1
        return HabitStreak(count: count, period: current, previousCount: streak.count, previousPeriod: streak.period)
    }

    /// The streak after the habit was marked open again at `now`: this period no longer counts.
    static func markedOpen(_ streak: HabitStreak?, habit: HabitSnapshot, now: Date, calendar: Calendar = .current) -> HabitStreak? {
        guard let streak, streak.period == period(of: habit, at: now, calendar: calendar) else { return streak }
        guard let previousPeriod = streak.previousPeriod, streak.previousCount > 0 else { return nil }
        return HabitStreak(count: streak.previousCount, period: previousPeriod)
    }

    /// What the streak shows at `date`: it lasts while this period or the one before was done,
    /// so a habit that isn't done yet today keeps its streak until the day is over.
    static func count(
        _ streak: HabitStreak?, habit: HabitSnapshot, lastDone: Date?, at date: Date, calendar: Calendar = .current
    ) -> Int {
        let current = period(of: habit, at: date, calendar: calendar)
        guard let streak else {
            // Done before streaks existed (or never): the last done period counts as 1 while
            // the streak still runs (this period or the one before), like marking it would.
            guard let lastDone, lastDone <= date else { return 0 }
            let donePeriod = period(of: habit, at: lastDone, calendar: calendar)
            if donePeriod == current { return 1 }
            return donePeriod == previousPeriod(of: habit, before: current, calendar: calendar) ? 1 : 0
        }
        if streak.period == current { return streak.count }
        if let previous = previousPeriod(of: habit, before: current, calendar: calendar), streak.period == previous {
            return streak.count
        }
        return 0
    }
}

/// The streaks of normal habits, by habit id, next to `HabitStatusStorage` in the App Group.
enum HabitStreakStorage {
    static let fileName = "habit-streaks.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func url(nextTo statusURL: URL) -> URL {
        statusURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [UUID: HabitStreak] {
        (try? SafeJSONFile.read(from: url, empty: [UUID: HabitStreak]())) ?? [:]
    }

    static func save(_ streaks: [UUID: HabitStreak], to url: URL = defaultURL) throws {
        try SafeJSONFile.write(streaks, to: url)
    }
}

extension GitHubStatus {
    /// Days in a row with a contribution, up to today; today without one doesn't break it yet.
    /// Limited to the days kept (`GitHubContributions.keptDays`).
    func streak(at date: Date, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: date)
        var count = 0
        var offset = didContribute(on: today, calendar: calendar) ? 0 : 1
        while let day = calendar.date(byAdding: .day, value: -offset, to: today), didContribute(on: day, calendar: calendar) {
            count += 1
            offset += 1
        }
        return count
    }
}

extension DuolingoStatus {
    /// Duolingo's streak while it runs (extended today or yesterday), else 0.
    func currentStreak(at date: Date, calendar: Calendar = .current) -> Int {
        guard let lastPracticeDay else { return 0 }
        let today = GitHubContributions.dayKey(date, calendar: calendar)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: date).map { GitHubContributions.dayKey($0, calendar: calendar) }
        return lastPracticeDay == today || lastPracticeDay == yesterday ? streak : 0
    }
}
