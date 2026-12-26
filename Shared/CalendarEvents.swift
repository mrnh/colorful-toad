import EventKit
import SwiftUI

/// Settings of a calendar component, besides the text style.
struct CalendarOptions: Codable, Hashable, Sendable {
    static let eventCountRange = 1...10

    /// How many upcoming events are listed, one per line.
    var maxEvents = 3
    var includesAllDay = true
    /// Calendars turned off by the user (`EKCalendar.calendarIdentifier`). New calendars are
    /// therefore included automatically.
    var excludedCalendarIDs: [String] = []

    init() {}

    private enum CodingKeys: String, CodingKey { case maxEvents, includesAllDay, excludedCalendarIDs }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = CalendarOptions()
        maxEvents = (try? c.decodeIfPresent(Int.self, forKey: .maxEvents)) ?? defaults.maxEvents
        includesAllDay = (try? c.decodeIfPresent(Bool.self, forKey: .includesAllDay)) ?? defaults.includesAllDay
        excludedCalendarIDs = (try? c.decodeIfPresent([String].self, forKey: .excludedCalendarIDs)) ?? []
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

/// A calendar tile: one event per line, each cut off with "…" when too long.
struct CalendarTileContent: View {
    let text: TextSnapshot
    let date: Date
    @Environment(\.widgetComponents) private var components
    @Environment(\.widgetTextScale) private var textScale

    var body: some View {
        let lines = CalendarText.lines(components.events, options: text.calendar ?? CalendarOptions(), at: date)
        // One event per line: the line spacing goes between them.
        VStack(alignment: text.alignment.horizontalAlignment, spacing: 1 + text.lineSpacing * textScale) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                StyledText(style: style(for: line), lineLimit: 1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func style(for line: String) -> TextStyle {
        var style = text.style
        style.text = line
        return style
    }
}
