import SwiftUI

/// Editable state behind the time period controls. Keeps every option's settings,
/// so switching the kind back and forth doesn't lose what the user picked.
struct ScheduleDraft: Equatable {
    var kind: Recurrence.Kind = .daily
    var weekdays: Set<Int> = []
    var interval: Int = 2
    var monthDay: Int = Calendar.current.component(.day, from: .now)
    var start: Date = Calendar.current.startOfDay(for: .now)
    /// When the status resets to open on due days, in minutes after midnight.
    var resetMinutes: Int = 0

    init(_ recurrence: Recurrence, resetMinutes: Int = 0) {
        self.resetMinutes = resetMinutes
        kind = recurrence.kind
        switch recurrence {
        case .daily, .everyWorkday:
            break
        case .weekly(let days):
            weekdays = days
        case .everyNthWeek(let n, let days, let date):
            interval = n
            weekdays = days
            start = date
        case .monthly(let day):
            monthDay = day
        case .everyNthDay(let n, let date):
            interval = n
            start = date
        }
        if weekdays.isEmpty {
            weekdays = [Calendar.current.component(.weekday, from: .now)]
        }
    }

    /// The finished value, or `nil` while it is incomplete (no weekday picked).
    var recurrence: Recurrence? {
        switch kind {
        case .daily: return .daily
        case .everyWorkday: return .everyWorkday
        case .weekly: return weekdays.isEmpty ? nil : .weekly(weekdays: weekdays)
        case .everyNthWeek: return weekdays.isEmpty ? nil : .everyNthWeek(interval: interval, weekdays: weekdays, start: start)
        case .monthly: return .monthly(day: monthDay)
        case .everyNthDay: return .everyNthDay(interval: interval, start: start)
        }
    }
}

/// "Status reset": when a done habit becomes open again (interval and time of day).
struct TimePeriodSection: View {
    @Binding var schedule: ScheduleDraft
    let accent: Color
    @State private var isPickingTime = false

    var body: some View {
        Section {
            HStack {
                Picker("Interval", selection: $schedule.kind) {
                    ForEach(Recurrence.Kind.allCases) { kind in
                        Text(kind.displayName).tag(kind)
                    }
                }
                // The time of day of the reset, in a small dialog.
                Button {
                    isPickingTime = true
                } label: {
                    Image(systemName: "clock")
                        .font(.body.weight(.medium))
                }
                .buttonStyle(.borderless)
                .padding(.leading, 16)
                .accessibilityLabel("Resets at")
                .accessibilityValue(resetTimeText)
                .popover(isPresented: $isPickingTime, arrowEdge: .top) {
                    VStack(spacing: 8) {
                        Text("Resets at")
                            .font(.headline)
                        DatePicker("Resets at", selection: resetTime, displayedComponents: .hourAndMinute)
                            .datePickerStyle(.wheel)
                            .labelsHidden()
                    }
                    .padding()
                    .presentationCompactAdaptation(.popover)
                }
            }

            switch schedule.kind {
            case .daily:
                EmptyView()
            case .weekly:
                WeekdayPicker(selection: $schedule.weekdays, accent: accent)
            case .everyNthWeek:
                Stepper("Every \(schedule.interval) weeks", value: $schedule.interval, in: 2...52)
                WeekdayPicker(selection: $schedule.weekdays, accent: accent)
                DatePicker("Starting", selection: $schedule.start, displayedComponents: .date)
            case .monthly:
                MonthDayPicker(selection: $schedule.monthDay, accent: accent)
            case .everyNthDay:
                Stepper("Every \(schedule.interval) days", value: $schedule.interval, in: 2...365)
                DatePicker("Starting", selection: $schedule.start, displayedComponents: .date)
            case .everyWorkday:
                EmptyView()
            }
        } header: {
            Text("Status reset")
        } footer: {
            Text(footer)
        }
    }

    /// `schedule.resetMinutes` as a time of day today, for the picker.
    private var resetTime: Binding<Date> {
        Binding {
            HabitStatus.resetTime(on: Calendar.current.startOfDay(for: .now), minutes: schedule.resetMinutes) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            schedule.resetMinutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }
    }

    private var footer: String {
        "\(dueText) The status goes back to open at \(resetTimeText) on due days."
    }

    private var resetTimeText: String {
        String(format: "%02d:%02d", schedule.resetMinutes / 60, schedule.resetMinutes % 60)
    }

    private var dueText: String {
        switch schedule.kind {
        case .daily: "Due every day."
        case .weekly: schedule.weekdays.isEmpty ? "Pick at least one day." : "Due every week on the selected days."
        case .everyNthWeek: schedule.weekdays.isEmpty ? "Pick at least one day." : "Due on the selected days every \(schedule.interval) weeks, counting from the start week."
        case .monthly: schedule.monthDay > 28 ? "In shorter months, due on the last day." : "Due on this day every month."
        case .everyNthDay: "Due every \(schedule.interval) days, counting from the start date."
        case .everyWorkday: "Due Monday to Friday."
        }
    }
}

/// Seven weekday circles in calendar order; several can be selected.
struct WeekdayPicker: View {
    @Binding var selection: Set<Int>
    let accent: Color

    var body: some View {
        let calendar = Calendar.current
        HStack(spacing: 6) {
            ForEach(Recurrence.orderedWeekdays(calendar: calendar), id: \.self) { weekday in
                let isOn = selection.contains(weekday)
                Text(calendar.veryShortWeekdaySymbols[weekday - 1])
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .foregroundStyle(isOn ? Color.white : Color.primary)
                    .background(isOn ? accent : Color.secondary.opacity(0.12), in: .circle)
                    .contentShape(.circle)
                    .onTapGesture {
                        if isOn { selection.remove(weekday) } else { selection.insert(weekday) }
                    }
                    .accessibilityLabel(calendar.weekdaySymbols[weekday - 1])
                    .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Calendar-style grid of days 1–31; one can be selected.
struct MonthDayPicker: View {
    @Binding var selection: Int
    let accent: Color

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
            ForEach(1...31, id: \.self) { day in
                let isOn = day == selection
                Text("\(day)")
                    .font(.subheadline.monospacedDigit())
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .foregroundStyle(isOn ? Color.white : Color.primary)
                    .background(isOn ? accent : Color.clear, in: .circle)
                    .contentShape(.rect)
                    .onTapGesture { selection = day }
                    .accessibilityLabel("Day \(day)")
                    .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.vertical, 4)
    }
}
