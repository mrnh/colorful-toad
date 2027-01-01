import Foundation

/// When a habit's status resets to "open": at `resetMinutes` after midnight on each day the
/// recurrence is due. A habit is done if it was last marked done at or after the most recent reset.
enum HabitStatus {
    /// Far enough back and ahead to cover the longest periods (every 52 weeks, every 365 days).
    static let searchDays = 400

    /// The latest reset at or before `date`, or `nil` if there is none in the last `searchDays`
    /// (for example, an "every nth day" habit whose start date lies in the future).
    static func lastReset(
        before date: Date, recurrence: Recurrence, resetMinutes: Int, calendar: Calendar = .current
    ) -> Date? {
        let today = calendar.startOfDay(for: date)
        for offset in 0...searchDays {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today),
                  recurrence.isDue(on: day, calendar: calendar),
                  let reset = resetTime(on: day, minutes: resetMinutes, calendar: calendar)
            else { continue }
            if reset <= date { return reset }
        }
        return nil
    }

    /// The first reset after `date`, or `nil` if there is none in the next `searchDays`.
    static func nextReset(
        after date: Date, recurrence: Recurrence, resetMinutes: Int, calendar: Calendar = .current
    ) -> Date? {
        let today = calendar.startOfDay(for: date)
        for offset in 0...searchDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  recurrence.isDue(on: day, calendar: calendar),
                  let reset = resetTime(on: day, minutes: resetMinutes, calendar: calendar)
            else { continue }
            if reset > date { return reset }
        }
        return nil
    }

    /// Whether a habit last marked done at `lastDone` is still done at `date`.
    static func isDone(
        lastDone: Date?, at date: Date, recurrence: Recurrence, resetMinutes: Int, calendar: Calendar = .current
    ) -> Bool {
        guard let lastDone, lastDone <= date else { return false }
        guard let reset = lastReset(before: date, recurrence: recurrence, resetMinutes: resetMinutes, calendar: calendar)
        else { return true }
        return lastDone >= reset
    }

    static func resetTime(on day: Date, minutes: Int, calendar: Calendar = .current) -> Date? {
        let clamped = min(max(minutes, 0), 24 * 60 - 1)
        return calendar.date(bySettingHour: clamped / 60, minute: clamped % 60, second: 0, of: day)
    }
}

/// When each habit was last marked done, by habit id. One JSON file in the App Group, so the
/// app and the widget's tap action share it. Only the latest time is kept.
enum HabitStatusStorage {
    static let fileName = "habit-status.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [UUID: Date] {
        (try? read(from: url)) ?? [:]
    }

    /// Like `load`, but throws if the file exists and can't be read right now.
    static func read(from url: URL = defaultURL) throws -> [UUID: Date] {
        try SafeJSONFile.read(from: url, empty: [:])
    }

    static func save(_ lastDone: [UUID: Date], to url: URL = defaultURL) throws {
        try SafeJSONFile.write(lastDone, to: url)
    }

    /// Open → done (remembers `now`), done → open (forgets it). Returns the new "done" state.
    /// Also counts the habit's streak (`HabitStreakStorage`, next to `url`).
    @discardableResult
    static func toggle(_ habit: HabitSnapshot, now: Date = .now, at url: URL = defaultURL) throws -> Bool {
        var lastDone = try read(from: url)
        let previous = lastDone[habit.id]
        let wasDone = habit.isDone(lastDone: previous, at: now)
        lastDone[habit.id] = wasDone ? nil : now
        try save(lastDone, to: url)

        let streakURL = HabitStreakStorage.url(nextTo: url)
        var streaks = HabitStreakStorage.load(from: streakURL)
        streaks[habit.id] = wasDone
            ? HabitStreaks.markedOpen(streaks[habit.id], habit: habit, now: now)
            : HabitStreaks.markedDone(streaks[habit.id], habit: habit, lastDone: previous, now: now)
        try? HabitStreakStorage.save(streaks, to: streakURL)
        return !wasDone
    }
}

extension HabitSnapshot {
    func isDone(lastDone: Date?, at date: Date, calendar: Calendar = .current) -> Bool {
        HabitStatus.isDone(lastDone: lastDone, at: date, recurrence: recurrence, resetMinutes: resetMinutes, calendar: calendar)
    }

    func nextReset(after date: Date, calendar: Calendar = .current) -> Date? {
        HabitStatus.nextReset(after: date, recurrence: recurrence, resetMinutes: resetMinutes, calendar: calendar)
    }
}
