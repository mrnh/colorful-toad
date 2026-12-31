import EventKit
import SwiftUI

/// How a calendar component arranges its events.
enum CalendarLayout: String, Codable, CaseIterable, Identifiable, Sendable {
    /// One line per event: "Fri 14:00 Dentist".
    case list
    /// Two columns, "Today" and "Tomorrow", divided by a thin line.
    case todayTomorrow
    /// A heading per day ("Today", "Tomorrow", "Mon"), the events below.
    case byDay
    /// Only the next event: its title large, the time below.
    case nextEvent
    /// Today's events without weekdays.
    case todayOnly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .list: "List"
        case .todayTomorrow: "Today | Tomorrow"
        case .byDay: "Grouped by day"
        case .nextEvent: "Next event"
        case .todayOnly: "Today only"
        }
    }

    var footer: String {
        switch self {
        case .list: "Upcoming events from today to the end of the day after tomorrow, one per line, e.g. “Fri 14:00 Dentist”."
        case .todayTomorrow: "Two columns, today and tomorrow, with up to this many events each."
        case .byDay: "Today, tomorrow and the day after, each with a heading. The number counts all events together."
        case .nextEvent: "Only the next event: its title large, the time below."
        case .todayOnly: "Today's remaining events, e.g. “14:00 Dentist”."
        }
    }
}

/// Settings of a calendar component, besides the text style.
struct CalendarOptions: Codable, Hashable, Sendable {
    static let eventCountRange = 1...10

    /// How many upcoming events are listed, one per line.
    var maxEvents = 3
    var includesAllDay = true
    /// Calendars turned off by the user (`EKCalendar.calendarIdentifier`). New calendars are
    /// therefore included automatically.
    var excludedCalendarIDs: [String] = []
    var layout: CalendarLayout = .list
    /// Today | Tomorrow: the thin line between the columns.
    var showsDivider = true

    init() {}

    private enum CodingKeys: String, CodingKey { case maxEvents, includesAllDay, excludedCalendarIDs, layout, showsDivider }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = CalendarOptions()
        maxEvents = (try? c.decodeIfPresent(Int.self, forKey: .maxEvents)) ?? defaults.maxEvents
        includesAllDay = (try? c.decodeIfPresent(Bool.self, forKey: .includesAllDay)) ?? defaults.includesAllDay
        excludedCalendarIDs = (try? c.decodeIfPresent([String].self, forKey: .excludedCalendarIDs)) ?? []
        layout = (try? c.decodeIfPresent(CalendarLayout.self, forKey: .layout)) ?? .list
        showsDivider = (try? c.decodeIfPresent(Bool.self, forKey: .showsDivider)) ?? true
    }

    static func decoded(from json: String) -> CalendarOptions {
        guard let data = json.data(using: .utf8),
              let options = try? JSONDecoder().decode(CalendarOptions.self, from: data) else { return CalendarOptions() }
        return options
    }

    var json: String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

/// One event, as tiles need it.
struct CalendarEvent: Codable, Hashable, Sendable {
    var title: String
    var start: Date
    var end: Date
    var isAllDay: Bool
    var calendarID: String
}

/// A calendar the user can turn on or off.
struct CalendarInfo: Hashable, Identifiable, Sendable {
    var id: String
    var title: String
    var colorHex: String
}

/// Reads events with EventKit. Used by the app and the widget (both need full calendar access,
/// which the user grants to the app).
enum CalendarReader {
    static var hasAccess: Bool {
        EKEventStore.authorizationStatus(for: .event) == .fullAccess
    }

    /// Today through the end of the day after tomorrow.
    static func range(at date: Date, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let today = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 3, to: today) ?? date.addingTimeInterval(3 * 86_400)
        return (today, end)
    }

    /// All events from all calendars in `range(at:)`; the tiles filter them further.
    static func events(at date: Date = .now, store: EKEventStore = EKEventStore()) -> [CalendarEvent] {
        guard hasAccess else { return [] }
        let range = range(at: date)
        let predicate = store.predicateForEvents(withStart: range.start, end: range.end, calendars: nil)
        return store.events(matching: predicate).map { event in
            CalendarEvent(
                title: event.title ?? "",
                start: event.startDate,
                end: event.endDate,
                isAllDay: event.isAllDay,
                calendarID: event.calendar.calendarIdentifier
            )
        }
        .sorted { $0.start < $1.start }
    }

    static func calendars(store: EKEventStore = EKEventStore()) -> [CalendarInfo] {
        guard hasAccess else { return [] }
        return store.calendars(for: .event)
            .map { CalendarInfo(id: $0.calendarIdentifier, title: $0.title, colorHex: HexColor.string(from: Color(cgColor: $0.cgColor))) }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }
}

/// Picks and writes the lines a calendar tile shows.
enum CalendarText {
    static let empty = "No upcoming events"
    static let noAccess = "No calendar access"

    /// Upcoming events at `date`: not ended yet, starting before the end of the day after
    /// tomorrow, in an included calendar, all-day ones only if wanted; earliest first.
    static func upcoming(_ events: [CalendarEvent], options: CalendarOptions, at date: Date, calendar: Calendar = .current) -> [CalendarEvent] {
        let end = CalendarReader.range(at: date, calendar: calendar).end
        let excluded = Set(options.excludedCalendarIDs)
        return events
            .filter { $0.end > date && $0.start < end && !excluded.contains($0.calendarID) && (options.includesAllDay || !$0.isAllDay) }
            .sorted { ($0.start, $0.title) < ($1.start, $1.title) }
            .prefix(max(options.maxEvents, 1))
            .map { $0 }
    }

    /// "Fri 14:00 Dentist", or "Fri · Dentist" for an all-day event. An event that started
    /// on an earlier day shows today's weekday.
    static func line(_ event: CalendarEvent, at date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.calendar = Calendar(identifier: .gregorian)
        let shown = max(event.start, Calendar.current.startOfDay(for: date))
        formatter.dateFormat = "EEE"
        let weekday = formatter.string(from: event.isAllDay ? shown : event.start)
        let title = event.title.isEmpty ? "–" : event.title
        if event.isAllDay { return "\(weekday) · \(title)" }
        formatter.dateFormat = "HH:mm"
        return "\(weekday) \(formatter.string(from: event.start)) \(title)"
    }

    static func lines(_ events: [CalendarEvent], options: CalendarOptions, at date: Date) -> [String] {
        let upcoming = upcoming(events, options: options, at: date)
        return upcoming.isEmpty ? [empty] : upcoming.map { line($0, at: date) }
    }

    /// Shown in italics for a day without events.
    static let noEvents = "no events"
    static let noEventsToday = "no more events today"

    /// The placeholders for an empty day (drawn in italics).
    static func isEmptyDayText(_ line: String) -> Bool {
        line == noEvents || line == noEventsToday
    }

    /// One day's column or group.
    struct Day: Equatable {
        /// "Today", "Tomorrow" or the weekday ("Mon").
        var heading: String
        /// "Holiday" (all day), "14:00 Dentist"; all-day events first.
        var lines: [String]
    }

    /// The events of the day `offset` days after `date`'s (0 = today) that haven't ended,
    /// all-day ones first, then by start. An event belongs to the day it starts on, or to
    /// today if it started earlier.
    static func events(_ events: [CalendarEvent], options: CalendarOptions, dayOffset: Int, at date: Date,
                       calendar: Calendar = .current) -> [CalendarEvent] {
        let today = calendar.startOfDay(for: date)
        guard let dayStart = calendar.date(byAdding: .day, value: dayOffset, to: today),
              let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return [] }
        let excluded = Set(options.excludedCalendarIDs)
        return events
            .filter { event in
                let shownStart = max(event.start, today)
                return event.end > date && shownStart >= dayStart && shownStart < dayEnd
                    && !excluded.contains(event.calendarID) && (options.includesAllDay || !event.isAllDay)
            }
            .sorted { ($0.isAllDay ? 0 : 1, $0.start, $0.title) < ($1.isAllDay ? 0 : 1, $1.start, $1.title) }
    }

    /// "14:00 Dentist", or just "Holiday" for an all-day event.
    static func timeLine(_ event: CalendarEvent, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let title = event.title.isEmpty ? "–" : event.title
        if event.isAllDay { return title }
        return "\(time(event.start, locale: locale, timeZone: timeZone)) \(title)"
    }

    static func time(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    /// "Today", "Tomorrow", then the weekday.
    static func heading(dayOffset: Int, at date: Date, locale: Locale = .current, calendar: Calendar = .current) -> String {
        switch dayOffset {
        case 0: return "Today"
        case 1: return "Tomorrow"
        default:
            let day = calendar.date(byAdding: .day, value: dayOffset, to: calendar.startOfDay(for: date)) ?? date
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.timeZone = calendar.timeZone
            formatter.dateFormat = "EEE"
            return formatter.string(from: day)
        }
    }

    /// Today | Tomorrow: two days with up to `maxEvents` each; "no events" when empty.
    static func todayAndTomorrow(_ events: [CalendarEvent], options: CalendarOptions, at date: Date,
                                 calendar: Calendar = .current) -> [Day] {
        (0...1).map { offset in
            let lines = Self.events(events, options: options, dayOffset: offset, at: date, calendar: calendar)
                .prefix(max(options.maxEvents, 1)).map { timeLine($0) }
            return Day(heading: heading(dayOffset: offset, at: date, calendar: calendar), lines: lines.isEmpty ? [noEvents] : lines)
        }
    }

    /// Grouped by day: the days with events, `maxEvents` in total; empty when nothing is coming up.
    static func byDay(_ events: [CalendarEvent], options: CalendarOptions, at date: Date,
                      calendar: Calendar = .current) -> [Day] {
        var remaining = max(options.maxEvents, 1)
        var days: [Day] = []
        for offset in 0...2 where remaining > 0 {
            let lines = Self.events(events, options: options, dayOffset: offset, at: date, calendar: calendar)
                .prefix(remaining).map { timeLine($0) }
            guard !lines.isEmpty else { continue }
            remaining -= lines.count
            days.append(Day(heading: heading(dayOffset: offset, at: date, calendar: calendar), lines: Array(lines)))
        }
        return days
    }

    /// Today only: today's remaining events, at most `maxEvents`.
    static func todayLines(_ events: [CalendarEvent], options: CalendarOptions, at date: Date,
                           calendar: Calendar = .current) -> [String] {
        let lines = Self.events(events, options: options, dayOffset: 0, at: date, calendar: calendar)
            .prefix(max(options.maxEvents, 1)).map { timeLine($0) }
        return lines.isEmpty ? [noEventsToday] : Array(lines)
    }

    /// The next event (in progress or upcoming) and its time: "14:00–15:00", "Tomorrow 14:00–15:00",
    /// "All day", "Mon · All day". `nil` when nothing is coming up.
    static func next(_ events: [CalendarEvent], options: CalendarOptions, at date: Date,
                     calendar: Calendar = .current) -> (title: String, time: String)? {
        var all = options
        all.maxEvents = 100
        // Timed events first: an all-day event only when no timed one is coming up.
        let candidates = upcoming(events, options: all, at: date, calendar: calendar)
        guard let event = candidates.first(where: { !$0.isAllDay }) ?? candidates.first else { return nil }
        let today = calendar.startOfDay(for: date)
        let shown = calendar.startOfDay(for: max(event.start, today))
        let offset = calendar.dateComponents([.day], from: today, to: shown).day ?? 0
        let day = offset == 0 ? "" : heading(dayOffset: offset, at: date, calendar: calendar)
        let time = event.isAllDay
            ? (day.isEmpty ? "All day" : "\(day) · All day")
            : [day, "\(Self.time(event.start))–\(Self.time(event.end))"].filter { !$0.isEmpty }.joined(separator: " ")
        return (event.title.isEmpty ? "–" : event.title, time)
    }

    /// The tile's text as plain lines, for the Components list.
    static func summaryLines(_ events: [CalendarEvent], options: CalendarOptions, at date: Date) -> [String] {
        switch options.layout {
        case .list:
            return lines(events, options: options, at: date)
        case .todayTomorrow:
            return todayAndTomorrow(events, options: options, at: date).map { "\($0.heading): \($0.lines.joined(separator: ", "))" }
        case .byDay:
            let days = byDay(events, options: options, at: date)
            return days.isEmpty ? [empty] : days.map { "\($0.heading): \($0.lines.joined(separator: ", "))" }
        case .nextEvent:
            return next(events, options: options, at: date).map { ["\($0.title) \($0.time)"] } ?? [empty]
        case .todayOnly:
            return todayLines(events, options: options, at: date)
        }
    }

    /// When the list changes on its own: events starting or ending, and midnight.
    static func changes(_ events: [CalendarEvent], after date: Date, calendar: Calendar = .current) -> [Date] {
        let end = CalendarReader.range(at: date, calendar: calendar).end
        var moments = Set(events.flatMap { [$0.start, $0.end] }.filter { $0 > date && $0 <= end })
        if let midnight = calendar.nextDate(after: date, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) {
            moments.insert(midnight)
        }
        return moments.sorted()
    }
}

/// A calendar tile in the chosen layout; every line is cut off with "…" when too long.
struct CalendarTileContent: View {
    let text: TextSnapshot
    let date: Date
    @Environment(\.widgetComponents) private var components
    @Environment(\.widgetTextScale) private var textScale

    private var options: CalendarOptions { text.calendar ?? CalendarOptions() }
    /// The line spacing goes between events.
    private var spacing: CGFloat { 1 + text.lineSpacing * textScale }
    private var alignment: HorizontalAlignment { text.alignment.horizontalAlignment }

    var body: some View {
        Group {
            if components.hasCalendarAccess {
                content
            } else {
                lines([CalendarText.noAccess])
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var content: some View {
        switch options.layout {
        case .list:
            lines(CalendarText.lines(components.events, options: options, at: date))
        case .todayOnly:
            lines(CalendarText.todayLines(components.events, options: options, at: date))
        case .todayTomorrow:
            let days = CalendarText.todayAndTomorrow(components.events, options: options, at: date)
            HStack(alignment: .top, spacing: 6 * textScale) {
                ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                    if index > 0 && options.showsDivider {
                        Rectangle()
                            .fill(text.style.color.opacity(0.25))
                            .frame(width: 1)
                    }
                    group(day)
                        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .top))
                }
            }
            // As tall as the longer column: otherwise the divider stretches to the whole tile
            // and the columns jump to the top when it's turned on.
            .fixedSize(horizontal: false, vertical: true)
        case .byDay:
            let days = CalendarText.byDay(components.events, options: options, at: date)
            if days.isEmpty {
                lines([CalendarText.empty])
            } else {
                VStack(alignment: alignment, spacing: spacing + 3 * textScale) {
                    ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                        group(day)
                    }
                }
            }
        case .nextEvent:
            if let next = CalendarText.next(components.events, options: options, at: date) {
                VStack(alignment: alignment, spacing: spacing) {
                    StyledText(style: style(for: next.title, sizeFactor: 1.4, bold: true), lineLimit: 2)
                    StyledText(style: style(for: next.time), lineLimit: 1)
                }
            } else {
                lines([CalendarText.empty])
            }
        }
    }

    private func lines(_ lines: [String]) -> some View {
        VStack(alignment: alignment, spacing: spacing) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                StyledText(style: style(for: line), lineLimit: 1)
            }
        }
    }

    /// A bold heading, the day's events below.
    private func group(_ day: CalendarText.Day) -> some View {
        VStack(alignment: alignment, spacing: spacing) {
            StyledText(style: style(for: day.heading, bold: true), lineLimit: 1)
            ForEach(Array(day.lines.enumerated()), id: \.offset) { _, line in
                StyledText(style: style(for: line), lineLimit: 1)
            }
        }
    }

    private func style(for line: String, sizeFactor: Double = 1, bold: Bool = false) -> TextStyle {
        var style = text.style
        style.text = line
        style.textSize *= sizeFactor
        if bold { style.isBold = true }
        if CalendarText.isEmptyDayText(line) { style.isItalic = true }
        return style
    }
}
