import Foundation
import SwiftData
import Testing
@testable import ColorfulToad

@MainActor
struct HabitTests {
    let container: ModelContainer
    let context: ModelContext

    /// Fixed calendar and "today" so results don't depend on the machine's time zone or clock.
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()
    let today = Date(timeIntervalSince1970: 1_766_145_600) // 2025-12-19 12:00 UTC

    init() throws {
        container = try ModelContainer(
            for: Habit.self, HabitCompletion.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = container.mainContext
    }

    private func makeHabit(completedDaysAgo days: [Int]) -> Habit {
        let habit = Habit(name: "Test")
        context.insert(habit)
        for daysAgo in days {
            let date = calendar.date(byAdding: .day, value: -daysAgo, to: today)!
            habit.toggleCompletion(on: date, in: context, calendar: calendar)
        }
        return habit
    }

    @Test func newHabitHasNoStreak() {
        let habit = makeHabit(completedDaysAgo: [])
        #expect(habit.currentStreak(asOf: today, calendar: calendar) == 0)
        #expect(!habit.isCompleted(on: today, calendar: calendar))
    }

    @Test func streakCountsConsecutiveDaysIncludingToday() {
        let habit = makeHabit(completedDaysAgo: [0, 1, 2, 4])
        #expect(habit.currentStreak(asOf: today, calendar: calendar) == 3)
    }

    @Test func streakEndingYesterdayStillCounts() {
        let habit = makeHabit(completedDaysAgo: [1, 2])
        #expect(habit.currentStreak(asOf: today, calendar: calendar) == 2)
    }

    @Test func streakBreaksAfterMissedDay() {
        let habit = makeHabit(completedDaysAgo: [2, 3])
        #expect(habit.currentStreak(asOf: today, calendar: calendar) == 0)
    }

    @Test func toggleTwiceRemovesCompletion() throws {
        let habit = makeHabit(completedDaysAgo: [])
        habit.toggleCompletion(on: today, in: context, calendar: calendar)
        #expect(habit.isCompleted(on: today, calendar: calendar))

        habit.toggleCompletion(on: today, in: context, calendar: calendar)
        try context.save()
        #expect(!habit.isCompleted(on: today, calendar: calendar))
        #expect(try context.fetchCount(FetchDescriptor<HabitCompletion>()) == 0)
    }

    @Test func colorFallsBackToGreenForUnknownValue() {
        let habit = Habit(name: "Test", color: .blue)
        #expect(habit.color == .blue)
        habit.colorName = "not-a-color"
        #expect(habit.color == .green)
    }
}
