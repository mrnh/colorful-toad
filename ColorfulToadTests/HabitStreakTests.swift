import Foundation
import Testing
@testable import ColorfulToad

/// Streaks (0.41.0): due periods in a row, counted from the first mark on.
struct HabitStreakTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.firstWeekday = 2
        return c
    }()

    /// 2026-12-21 is a Monday.
    private func date(_ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    private func habit(_ recurrence: Recurrence = .daily) -> HabitSnapshot {
        HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                      colorHex: "#34C759", width: 1, height: 1, recurrence: recurrence)
    }

    private func done(_ streak: HabitStreak?, _ habit: HabitSnapshot, at now: Date, lastDone: Date? = nil) -> HabitStreak {
        HabitStreaks.markedDone(streak, habit: habit, lastDone: lastDone, now: now, calendar: calendar)
    }

    private func count(_ streak: HabitStreak?, _ habit: HabitSnapshot, at date: Date, lastDone: Date? = nil) -> Int {
        HabitStreaks.count(streak, habit: habit, lastDone: lastDone, at: date, calendar: calendar)
    }

    @Test func dailyCountsUpDayByDay() {
        let h = habit()
        var streak = done(nil, h, at: date(21))
        #expect(streak.count == 1)
        streak = done(streak, h, at: date(22))
        streak = done(streak, h, at: date(23))
        #expect(streak.count == 3)
        // Marking again in the same period changes nothing.
        #expect(done(streak, h, at: date(23, 20)).count == 3)
    }

    @Test func notDoneYetTodayKeepsTheStreakUntilTheDayIsOver() {
        let h = habit()
        let streak = done(done(nil, h, at: date(21)), h, at: date(22))
        #expect(count(streak, h, at: date(23, 18)) == 2)
        #expect(count(streak, h, at: date(24, 1)) == 0)
        // A missed day starts over at 1.
        #expect(done(streak, h, at: date(24)).count == 1)
    }

    @Test func unmarkingTakesOneStepBack() {
        let h = habit()
        let two = done(done(nil, h, at: date(21)), h, at: date(22))
        let back = HabitStreaks.markedOpen(two, habit: h, now: date(22, 13), calendar: calendar)
        #expect(back?.count == 1)
        #expect(count(back, h, at: date(22, 14)) == 1)
        // …and marking again gets it back to 2.
        #expect(done(back, h, at: date(22, 15)).count == 2)
        // Unmarking the very first mark leaves no streak.
        #expect(HabitStreaks.markedOpen(done(nil, h, at: date(21)), habit: h, now: date(21, 13), calendar: calendar) == nil)
    }

    @Test func weeklyHabitsCountPerDueDay() {
        let monWed = habit(.weekly(weekdays: [2, 4])) // Monday, Wednesday
        var streak = done(nil, monWed, at: date(21))   // Monday
        streak = done(streak, monWed, at: date(23))    // Wednesday
        #expect(streak.count == 2)
        // Thursday to Sunday aren't due: the streak holds.
        #expect(count(streak, monWed, at: date(27, 20)) == 2)
        streak = done(streak, monWed, at: date(28))    // next Monday
        #expect(streak.count == 3)
    }

    @Test func habitsDoneBeforeStreaksExistedCount() {
        let h = habit()
        // Done today, no streak yet: shows 1.
        #expect(count(nil, h, at: date(21, 18), lastDone: date(21, 9)) == 1)
        // Done yesterday: still 1 today (marking today makes it 2, not a jump from 0).
        #expect(count(nil, h, at: date(22, 18), lastDone: date(21, 9)) == 1)
        #expect(count(nil, h, at: date(23, 18), lastDone: date(21, 9)) == 0)
        // Done yesterday, marked today: 2.
        #expect(done(nil, h, at: date(22), lastDone: date(21, 9)).count == 2)
    }

    @Test func githubCountsDaysInARow() {
        var status = GitHubStatus()
        status.levels = ["2026-12-20": 1, "2026-12-21": 3, "2026-12-22": 2, "2026-12-23": 0]
        #expect(status.streak(at: date(22), calendar: calendar) == 3)
        // Nothing yet today: yesterday's streak still counts.
        #expect(status.streak(at: date(23), calendar: calendar) == 3)
        #expect(status.streak(at: date(24), calendar: calendar) == 0)
    }

    @Test func duolingoStreakEndsAfterAMissedDay() {
        var status = DuolingoStatus()
        status.lastPracticeDay = "2026-12-22"
        status.streak = 40
        #expect(status.currentStreak(at: date(22), calendar: calendar) == 40)
        #expect(status.currentStreak(at: date(23), calendar: calendar) == 40)
        #expect(status.currentStreak(at: date(24), calendar: calendar) == 0)
    }

    /// Through the same storage calls as a tap: every step changes the streak by exactly 1.
    @Test func togglingStepsByOne() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("streak-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent(HabitStatusStorage.fileName)
        let streakURL = HabitStreakStorage.url(nextTo: url)
        let h = habit()
        let cal = Calendar.current
        let today = cal.date(bySettingHour: 12, minute: 0, second: 0, of: .now)!
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
        func shown(at date: Date) -> Int {
            HabitStreaks.count(HabitStreakStorage.load(from: streakURL)[h.id], habit: h,
                               lastDone: HabitStatusStorage.load(from: url)[h.id], at: date)
        }
        try HabitStatusStorage.toggle(h, now: yesterday, at: url)
        #expect(shown(at: yesterday) == 1)
        #expect(shown(at: today) == 1)
        try HabitStatusStorage.toggle(h, now: today, at: url)
        #expect(shown(at: today) == 2)
        try HabitStatusStorage.toggle(h, now: today.addingTimeInterval(60), at: url)
        #expect(shown(at: today.addingTimeInterval(61)) == 1)
        try HabitStatusStorage.toggle(h, now: today.addingTimeInterval(120), at: url)
        #expect(shown(at: today.addingTimeInterval(121)) == 2)
    }

    @Test func toggleSavesTheStreak() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("streak-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent(HabitStatusStorage.fileName)
        let h = habit()
        try HabitStatusStorage.toggle(h, now: .now, at: url)
        let streakURL = HabitStreakStorage.url(nextTo: url)
        #expect(HabitStreakStorage.load(from: streakURL)[h.id]?.count == 1)
        try HabitStatusStorage.toggle(h, now: .now, at: url)
        #expect(HabitStreakStorage.load(from: streakURL)[h.id] == nil)
    }
}
