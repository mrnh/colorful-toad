import Foundation
import Testing
@testable import ColorfulToad

/// The Calendar component: which events are listed and how each line reads.
struct CalendarComponentTests {
    let utc = TimeZone(identifier: "UTC")!
    let english = Locale(identifier: "en_US")

    /// Thursday 24 December 2026 at `hour`:`minute` in the test machine's time zone.
    private func dec(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func event(_ title: String, _ start: Date, _ end: Date, allDay: Bool = false, calendar: String = "home") -> CalendarEvent {
        CalendarEvent(title: title, start: start, end: end, isAllDay: allDay, calendarID: calendar)
    }

    var sample: [CalendarEvent] {
        [
            event("Running", dec(24, 7), dec(24, 8)),                  // over at 9:00
            event("Meeting", dec(24, 8, 50), dec(24, 9, 30)),         // in progress at 9:00
            event("Dentist", dec(25, 14), dec(25, 15)),
            event("Holiday", dec(26, 0), dec(27, 0), allDay: true),
            event("Work call", dec(26, 10), dec(26, 11), calendar: "work"),
            event("Too far", dec(27, 9), dec(27, 10)),                // after the day after tomorrow
        ]
    }

    @Test func listsUpcomingInOrderAndStopsAfterTheDayAfterTomorrow() {
        var options = CalendarOptions()
        options.maxEvents = 10
        let titles = CalendarText.upcoming(sample, options: options, at: dec(24, 9)).map(\.title)
        #expect(titles == ["Meeting", "Dentist", "Holiday", "Work call"])
    }

    @Test func respectsCountAllDayAndCalendars() {
        var options = CalendarOptions()
        options.maxEvents = 2
        #expect(CalendarText.upcoming(sample, options: options, at: dec(24, 9)).map(\.title) == ["Meeting", "Dentist"])
        options.maxEvents = 10
        options.includesAllDay = false
        options.excludedCalendarIDs = ["work"]
        #expect(CalendarText.upcoming(sample, options: options, at: dec(24, 9)).map(\.title) == ["Meeting", "Dentist"])
    }

    @Test func linesReadLikeFri1400() {
        let timed = event("Dentist", dec(25, 14), dec(25, 15))
        #expect(CalendarText.line(timed, at: dec(24, 9), locale: english, timeZone: .current) == "Fri 14:00 Dentist")
        let allDay = event("Holiday", dec(26, 0), dec(27, 0), allDay: true)
        #expect(CalendarText.line(allDay, at: dec(24, 9), locale: english, timeZone: .current) == "Sat · Holiday")
    }

    @Test func nothingUpcomingSaysSo() {
        #expect(CalendarText.lines([], options: CalendarOptions(), at: dec(24, 9)) == [CalendarText.empty])
    }

    @Test func widgetChangesWhenEventsStartOrEnd() {
        let changes = CalendarText.changes(sample, after: dec(24, 9))
        #expect(changes.contains(dec(24, 9, 30)))  // the meeting ends
        #expect(changes.contains(dec(25, 14)))     // the dentist starts
        #expect(changes.contains(dec(25, 0)))      // midnight
        #expect(!changes.contains(dec(24, 8)))     // already in the past
    }

    @Test func optionsSurviveJSON() {
        var options = CalendarOptions()
        options.maxEvents = 5
        options.excludedCalendarIDs = ["a"]
        #expect(CalendarOptions.decoded(from: options.json) == options)
        #expect(CalendarOptions.decoded(from: "") == CalendarOptions())
    }

    // MARK: - Layouts (0.32.0)

    @Test func layoutIsSavedAndOldOptionsAreLists() {
        var options = CalendarOptions()
        options.layout = .todayTomorrow
        #expect(CalendarOptions.decoded(from: options.json).layout == .todayTomorrow)
        #expect(CalendarOptions.decoded(from: #"{"maxEvents":4}"#).layout == .list)
    }

    @Test func todayAndTomorrowColumns() {
        var options = CalendarOptions()
        options.maxEvents = 1
        let days = CalendarText.todayAndTomorrow(sample, options: options, at: dec(24, 9))
        #expect(days.map(\.heading) == ["Today", "Tomorrow"])
        #expect(days[0].lines == ["\(CalendarText.time(dec(24, 8, 50))) Meeting"]) // counted per column
        #expect(days[1].lines == ["\(CalendarText.time(dec(25, 14))) Dentist"])
        // Nothing on a day: "no events", lower case (drawn in italics).
        #expect(CalendarText.noEvents == "no events" && CalendarText.isEmptyDayText(CalendarText.noEvents))
        let empty = CalendarText.todayAndTomorrow([], options: options, at: dec(24, 9))
        #expect(empty.map(\.lines) == [[CalendarText.noEvents], [CalendarText.noEvents]])
    }

    @Test func allDayEventsComeFirst() {
        let events = [event("Late", dec(26, 18), dec(26, 19)), event("Holiday", dec(26, 0), dec(27, 0), allDay: true)]
        let lines = CalendarText.events(events, options: CalendarOptions(), dayOffset: 0, at: dec(26, 9)).map { CalendarText.timeLine($0) }
        #expect(lines.first == "Holiday") // no "All day" in front
    }

    @Test func groupedByDayCountsAllEvents() {
        var options = CalendarOptions()
        options.maxEvents = 3
        let days = CalendarText.byDay(sample, options: options, at: dec(24, 9))
        #expect(Array(days.map(\.heading).prefix(2)) == ["Today", "Tomorrow"])
        #expect(days.flatMap(\.lines).count == 3)
        #expect(days.last?.lines.first == "Holiday") // the day after: all-day first
        #expect(CalendarText.byDay([], options: options, at: dec(24, 9)).isEmpty)
    }

    @Test func nextEventPrefersTimedOnes() {
        let next = CalendarText.next(sample, options: CalendarOptions(), at: dec(24, 9))
        #expect(next?.title == "Meeting")
        #expect(next?.time == "\(CalendarText.time(dec(24, 8, 50)))–\(CalendarText.time(dec(24, 9, 30)))")
        let tomorrow = CalendarText.next(sample, options: CalendarOptions(), at: dec(24, 10))
        #expect(tomorrow?.title == "Dentist")
        #expect(tomorrow?.time.hasPrefix("Tomorrow ") == true)
        #expect(CalendarText.next([], options: CalendarOptions(), at: dec(24, 9)) == nil)
    }

    @Test func todayOnlyShowsTodaysRest() {
        #expect(CalendarText.todayLines(sample, options: CalendarOptions(), at: dec(24, 9)) == ["\(CalendarText.time(dec(24, 8, 50))) Meeting"])
        #expect(CalendarText.todayLines(sample, options: CalendarOptions(), at: dec(24, 23)) == [CalendarText.noEventsToday])
    }

    @Test func dividerIsOnByDefaultAndCanBeTurnedOff() {
        #expect(CalendarOptions().showsDivider)
        #expect(CalendarOptions.decoded(from: #"{"layout":"todayTomorrow"}"#).showsDivider)
        var options = CalendarOptions()
        options.showsDivider = false
        #expect(!CalendarOptions.decoded(from: options.json).showsDivider)
    }
}
