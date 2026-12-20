import Foundation
import Testing
@testable import ColorfulToad

struct HabitStatusTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        c.firstWeekday = 2
        return c
    }()

    /// 2026-12-21 is a Monday.
    private func date(_ day: Int, _ hour: Int = 12, _ minute: Int = 0, month: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    private func done(_ lastDone: Date?, at now: Date, _ recurrence: Recurrence, reset: Int = 0) -> Bool {
        HabitStatus.isDone(lastDone: lastDone, at: now, recurrence: recurrence, resetMinutes: reset, calendar: calendar)
    }

    @Test func neverDoneIsOpen() {
        #expect(!done(nil, at: date(21), .daily))
    }

    @Test func dailyResetsAtMidnightByDefault() {
        #expect(done(date(21, 9), at: date(21, 23, 59), .daily))
        #expect(!done(date(21, 9), at: date(22, 0, 0), .daily))
    }

    @Test func dailyResetsAtTheChosenTime() {
        let fourAM = 4 * 60
        // Done at 1 AM belongs to the previous day's period, which ends at 4 AM.
        #expect(done(date(22, 1), at: date(22, 3, 59), .daily, reset: fourAM))
        #expect(!done(date(22, 1), at: date(22, 4, 0), .daily, reset: fourAM))
        #expect(done(date(22, 4, 1), at: date(23, 3), .daily, reset: fourAM))
    }

    @Test func weeklyStaysDoneUntilTheNextDueDay() {
        let monWed = Recurrence.weekly(weekdays: [2, 4]) // Monday, Wednesday
        #expect(done(date(21, 8), at: date(22, 20), monWed))       // Tuesday: still done
        #expect(done(date(21, 8), at: date(22, 23, 59), monWed))
        #expect(!done(date(21, 8), at: date(23, 0, 1), monWed))    // Wednesday 00:00: open
    }

    @Test func doneBeforeTheFirstDueDayCounts() {
        // Every 3 days from a start in the future: no reset has happened yet.
        let later = Recurrence.everyNthDay(interval: 3, start: date(28))
        #expect(done(date(21), at: date(22), later))
    }

    @Test func nextResetIsTheNextDueDayAtTheResetTime() {
        let monWed = Recurrence.weekly(weekdays: [2, 4])
        let next = HabitStatus.nextReset(after: date(21, 12), recurrence: monWed, resetMinutes: 6 * 60 + 30, calendar: calendar)
        #expect(next == date(23, 6, 30))
        let sameDay = HabitStatus.nextReset(after: date(21, 5), recurrence: .daily, resetMinutes: 6 * 60, calendar: calendar)
        #expect(sameDay == date(21, 6))
    }

    @Test func monthlyResetsOnItsDay() {
        let monthly = Recurrence.monthly(day: 15)
        #expect(done(date(15, 10), at: date(31, 23), monthly))
        let jan15 = calendar.date(from: DateComponents(year: 2027, month: 1, day: 15, hour: 0, minute: 0))!
        #expect(done(date(15, 10), at: jan15.addingTimeInterval(-60), monthly))
        #expect(!done(date(15, 10), at: jan15, monthly))
    }

    @Test func toggleMarksDoneAndBackToOpen() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("status-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let habit = HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 1, height: 1)
        let now = Date.now
        #expect(try HabitStatusStorage.toggle(habit, now: now, at: url))
        #expect(habit.isDone(lastDone: HabitStatusStorage.load(from: url)[habit.id], at: now))
        #expect(try !HabitStatusStorage.toggle(habit, now: now, at: url))
        #expect(HabitStatusStorage.load(from: url)[habit.id] == nil)
    }

    @Test func snapshotsSavedBeforeStatusStillDecode() throws {
        let json = ##"[{"id":"\##(UUID().uuidString)","title":"Read","iconName":"book.fill","shapeName":"hexagon","colorHex":"#FF9F0A","width":2,"height":1}]"##
        let habits = try JSONDecoder().decode([HabitSnapshot].self, from: Data(json.utf8))
        #expect(habits.first?.recurrence == .daily)
        #expect(habits.first?.resetMinutes == 0)
    }

    @Test func componentsReportStatusAtTheirDate() {
        let habit = HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 1, height: 1)
        var components = WidgetComponents(habits: [habit.id: habit], lastDone: [habit.id: .now], date: .now)
        #expect(components.isDone(habit.id))
        components.date = Date.now.addingTimeInterval(2 * 24 * 3600)
        #expect(!components.isDone(habit.id))
    }
}
