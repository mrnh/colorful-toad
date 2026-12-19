import Foundation
import SwiftData

/// A habit the user wants to build, e.g. "Drink water" or "Read 10 pages".
@Model
final class Habit {
    var name: String
    var emoji: String
    /// Raw value of `HabitColor`. Stored as a string so the schema stays simple.
    var colorName: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \HabitCompletion.habit)
    var completions: [HabitCompletion] = []

    init(
        name: String,
        emoji: String = "✅",
        color: HabitColor = .green,
        createdAt: Date = .now
    ) {
        self.name = name
        self.emoji = emoji
        self.colorName = color.rawValue
        self.createdAt = createdAt
    }

    var color: HabitColor {
        get { HabitColor(rawValue: colorName) ?? .green }
        set { colorName = newValue.rawValue }
    }
}

// MARK: - Tracking logic

extension Habit {
    func isCompleted(on day: Date, calendar: Calendar = .current) -> Bool {
        completions.contains { calendar.isDate($0.date, inSameDayAs: day) }
    }

    /// Marks the habit as done on `day`, or un-marks it if it already was.
    func toggleCompletion(on day: Date = .now, in context: ModelContext, calendar: Calendar = .current) {
        if let existing = completions.first(where: { calendar.isDate($0.date, inSameDayAs: day) }) {
            completions.removeAll { $0 === existing }
            context.delete(existing)
        } else {
            let completion = HabitCompletion(date: day)
            context.insert(completion)
            completions.append(completion)
        }
    }

    /// Number of consecutive days completed, ending today.
    /// If today is not done yet, a streak ending yesterday still counts.
    func currentStreak(asOf today: Date = .now, calendar: Calendar = .current) -> Int {
        let completedDays = Set(completions.map { calendar.startOfDay(for: $0.date) })
        var day = calendar.startOfDay(for: today)

        if !completedDays.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }

        var streak = 0
        while completedDays.contains(day) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }
}
