import Foundation
import SwiftData
import Testing
@testable import ColorfulToad

struct RecurrenceTests {
    /// Gregorian, Monday first, UTC: results don't depend on the test machine.
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    // 2026-12-21 is a Monday.
    private let monday = 2, tuesday = 3, thursday = 5, saturday = 7, sunday = 1

    @Test func dailyIsAlwaysDue() {
        #expect(Recurrence.daily.isDue(on: date(2026, 12, 21), calendar: calendar))
    }

    @Test func weeklyOnSeveralDays() {
        let rule = Recurrence.weekly(weekdays: [monday, thursday])
        #expect(rule.isDue(on: date(2026, 12, 21), calendar: calendar))   // Mon
        #expect(!rule.isDue(on: date(2026, 12, 22), calendar: calendar))  // Tue
        #expect(rule.isDue(on: date(2026, 12, 24), calendar: calendar))   // Thu
    }

    @Test func everySecondWeekCountsFromStartWeek() {
        // Start on Wednesday 2026-12-23: its week (Mon 21st) counts as week 0.
        let rule = Recurrence.everyNthWeek(interval: 2, weekdays: [monday], start: date(2026, 12, 23))
        #expect(rule.isDue(on: date(2026, 12, 21), calendar: calendar))   // week 0
        #expect(!rule.isDue(on: date(2026, 12, 28), calendar: calendar))  // week 1
        #expect(rule.isDue(on: date(2027, 1, 4), calendar: calendar))     // week 2
        #expect(!rule.isDue(on: date(2026, 12, 14), calendar: calendar))  // before start
    }

    @Test func monthlyUsesLastDayInShortMonths() {
        let rule = Recurrence.monthly(day: 31)
        #expect(rule.isDue(on: date(2027, 1, 31), calendar: calendar))
        #expect(rule.isDue(on: date(2027, 2, 28), calendar: calendar))
        #expect(!rule.isDue(on: date(2027, 2, 27), calendar: calendar))
        #expect(rule.isDue(on: date(2028, 2, 29), calendar: calendar))    // leap year
        #expect(rule.isDue(on: date(2027, 4, 30), calendar: calendar))
    }

    @Test func monthlyOnRegularDay() {
        let rule = Recurrence.monthly(day: 15)
        #expect(rule.isDue(on: date(2027, 2, 15), calendar: calendar))
        #expect(!rule.isDue(on: date(2027, 2, 16), calendar: calendar))
    }

    @Test func everyThirdDayFromStart() {
        let rule = Recurrence.everyNthDay(interval: 3, start: date(2026, 12, 20))
        #expect(rule.isDue(on: date(2026, 12, 20), calendar: calendar))
        #expect(!rule.isDue(on: date(2026, 12, 21), calendar: calendar))
        #expect(rule.isDue(on: date(2026, 12, 23), calendar: calendar))
        #expect(rule.isDue(on: date(2027, 1, 1), calendar: calendar))     // 12 days later
        #expect(!rule.isDue(on: date(2026, 12, 17), calendar: calendar))  // before start
    }

    @Test func everyWorkdaySkipsWeekend() {
        #expect(Recurrence.everyWorkday.isDue(on: date(2026, 12, 25), calendar: calendar))  // Fri
        #expect(!Recurrence.everyWorkday.isDue(on: date(2026, 12, 26), calendar: calendar)) // Sat
        #expect(!Recurrence.everyWorkday.isDue(on: date(2026, 12, 27), calendar: calendar)) // Sun
    }

    @Test func codableRoundTrip() throws {
        let rules: [Recurrence] = [
            .daily, .weekly(weekdays: [2, 5]), .everyNthWeek(interval: 3, weekdays: [7], start: date(2026, 1, 1)),
            .monthly(day: 31), .everyNthDay(interval: 4, start: date(2026, 5, 5)), .everyWorkday,
        ]
        let data = try JSONEncoder().encode(rules)
        #expect(try JSONDecoder().decode([Recurrence].self, from: data) == rules)
    }

    @Test func weekdaysFollowCalendarOrder() {
        #expect(Recurrence.orderedWeekdays(calendar: calendar) == [2, 3, 4, 5, 6, 7, 1])
        #expect(Recurrence.weekly(weekdays: [sunday, monday, thursday]).summary(calendar: calendar) == "Mon, Thu, Sun")
    }

    @Test func summaries() {
        #expect(Recurrence.everyNthDay(interval: 3, start: .now).summary(calendar: calendar) == "Every 3 days")
        #expect(Recurrence.monthly(day: 5).summary(calendar: calendar) == "Monthly on day 5")
        #expect(Recurrence.everyNthWeek(interval: 2, weekdays: [tuesday, saturday], start: .now).summary(calendar: calendar) == "Every 2 weeks: Tue, Sat")
    }

    @Test func draftNeedsAWeekdayForWeeklyKinds() {
        var draft = ScheduleDraft(.weekly(weekdays: [monday]))
        #expect(draft.recurrence == .weekly(weekdays: [monday]))
        draft.weekdays = []
        #expect(draft.recurrence == nil)
        draft.kind = .daily
        #expect(draft.recurrence == .daily)
    }

    @Test func draftRoundTripsEveryKind() {
        let start = date(2026, 12, 20)
        let rules: [Recurrence] = [
            .daily, .weekly(weekdays: [2, 5]), .everyNthWeek(interval: 3, weekdays: [7], start: start),
            .monthly(day: 31), .everyNthDay(interval: 4, start: start), .everyWorkday,
        ]
        for rule in rules {
            #expect(ScheduleDraft(rule).recurrence == rule)
        }
    }
}

@MainActor
struct ListEntryRecurrenceTests {
    @Test func defaultsToDailyAndStoresChanges() throws {
        let container = try ModelContainer(for: ListEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let entry = ListEntry(title: "A", sortIndex: 0)
        container.mainContext.insert(entry)
        #expect(entry.recurrence == .daily)
        entry.recurrence = .monthly(day: 3)
        #expect(entry.recurrence == .monthly(day: 3))
        entry.recurrenceData = Data("garbage".utf8)
        #expect(entry.recurrence == .daily)
    }
}
