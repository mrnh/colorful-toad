import Foundation

/// When a list entry is due. Weekdays use `Calendar` numbering: 1 = Sunday … 7 = Saturday.
enum Recurrence: Codable, Hashable, Sendable {
    case daily
    /// On the chosen weekdays, every week.
    case weekly(weekdays: Set<Int>)
    /// On the chosen weekdays, every `interval` weeks, counting from the week of `start`.
    case everyNthWeek(interval: Int, weekdays: Set<Int>, start: Date)
    /// On day `day` (1…31) of each month; in shorter months on the last day.
    case monthly(day: Int)
    /// Every `interval` days, counting from `start`.
    case everyNthDay(interval: Int, start: Date)
    /// Monday to Friday (the calendar's non-weekend days).
    case everyWorkday

    static let `default` = Recurrence.daily

    var kind: Kind {
        switch self {
        case .daily: .daily
        case .weekly: .weekly
        case .everyNthWeek: .everyNthWeek
        case .monthly: .monthly
        case .everyNthDay: .everyNthDay
        case .everyWorkday: .everyWorkday
        }
    }

    enum Kind: String, CaseIterable, Identifiable, Sendable {
        case daily, weekly, everyNthWeek, monthly, everyNthDay, everyWorkday

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .daily: "Daily"
            case .weekly: "Weekly"
            case .everyNthWeek: "Every nth week"
            case .monthly: "Monthly"
            case .everyNthDay: "Every nth day"
            case .everyWorkday: "Every workday"
            }
        }
    }

    /// Whether the entry is due on `date`.
    func isDue(on date: Date, calendar: Calendar = .current) -> Bool {
        let weekday = calendar.component(.weekday, from: date)
        switch self {
        case .daily:
            return true
        case .weekly(let weekdays):
            return weekdays.contains(weekday)
        case .everyNthWeek(let interval, let weekdays, let start):
            guard interval > 0, weekdays.contains(weekday),
                  let startWeek = calendar.dateInterval(of: .weekOfYear, for: start)?.start,
                  let thisWeek = calendar.dateInterval(of: .weekOfYear, for: date)?.start,
                  let days = calendar.dateComponents([.day], from: startWeek, to: thisWeek).day
            else { return false }
            let weeks = Int((Double(days) / 7).rounded()) // rounding absorbs DST hour shifts
            return weeks >= 0 && weeks % interval == 0
        case .monthly(let day):
            guard let daysInMonth = calendar.range(of: .day, in: .month, for: date)?.count else { return false }
            return calendar.component(.day, from: date) == min(max(day, 1), daysInMonth)
        case .everyNthDay(let interval, let start):
            guard interval > 0,
                  let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: date)).day
            else { return false }
            return days >= 0 && days % interval == 0
        case .everyWorkday:
            return !calendar.isDateInWeekend(date)
        }
    }

    /// Short description for the list, e.g. "Mon, Thu" or "Every 3 days".
    func summary(calendar: Calendar = .current) -> String {
        switch self {
        case .daily:
            return "Daily"
        case .weekly(let weekdays):
            return Self.weekdayList(weekdays, calendar: calendar)
        case .everyNthWeek(let interval, let weekdays, _):
            let list = Self.weekdayList(weekdays, calendar: calendar)
            return interval == 1 ? list : "Every \(interval) weeks: \(list)"
        case .monthly(let day):
            return "Monthly on day \(day)"
        case .everyNthDay(let interval, _):
            return interval == 1 ? "Daily" : "Every \(interval) days"
        case .everyWorkday:
            return "Every workday"
        }
    }

    /// Weekday numbers in the order the calendar shows them (e.g. Monday first in Germany).
    static func orderedWeekdays(calendar: Calendar = .current) -> [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    static func weekdayList(_ weekdays: Set<Int>, calendar: Calendar = .current) -> String {
        let symbols = calendar.shortWeekdaySymbols
        return orderedWeekdays(calendar: calendar)
            .filter(weekdays.contains)
            .map { symbols[$0 - 1] }
            .joined(separator: ", ")
    }
}
