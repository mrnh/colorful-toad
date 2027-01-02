import Foundation
import SwiftUI

/// Horizontal alignment of a text component.
enum TextAlignmentOption: String, Codable, CaseIterable, Identifiable, Sendable {
    case leading, center, trailing

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .leading: "Left"
        case .center: "Center"
        case .trailing: "Right"
        }
    }

    var systemImage: String {
        switch self {
        case .leading: "text.alignleft"
        case .center: "text.aligncenter"
        case .trailing: "text.alignright"
        }
    }

    var textAlignment: TextAlignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }

    var horizontalAlignment: HorizontalAlignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }

    var frameAlignment: Alignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }
}

/// Vertical position of a text component's content in its tile (when it fits).
enum TextVerticalAlignment: String, Codable, CaseIterable, Identifiable, Sendable {
    case top, center, bottom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .top: "Top"
        case .center: "Center"
        case .bottom: "Bottom"
        }
    }

    var alignment: VerticalAlignment {
        switch self {
        case .top: .top
        case .center: .center
        case .bottom: .bottom
        }
    }
}

/// What a widget needs to know about a text component. Written by the app to the App Group
/// next to the habit snapshots; tiles refer to it by `id`.
struct TextSnapshot: Codable, Identifiable, Hashable, Sendable {
    static let textSizeRange: ClosedRange<Double> = 8...48
    static let defaultTextSize: Double = 17

    var id: UUID
    /// Shown in lists only.
    var name: String
    /// Shown in the widget.
    var text: String
    var width: Int
    var height: Int
    var font: WidgetFontStyle
    var textSize: Double
    /// "#RRGGBB", or empty for the system text color (black, or white in dark mode).
    var colorHex: String
    var isBold: Bool
    /// See `TextStyle.isLight`.
    var isLight = false
    var isItalic: Bool
    var alignment: TextAlignmentOption
    /// See `TextStyle.lineSpacing`.
    var lineSpacing: Double = 0
    /// A thin border around the tile (off by default).
    var showsBorder = false
    /// Extra space inside the tile, left and right / top and bottom, in points at widget
    /// size (0 = as before).
    var horizontalPadding: Double = 0
    var verticalPadding: Double = 0
    /// Where content that fits sits vertically; center as before 0.40.0.
    var verticalAlignment: TextVerticalAlignment = .center

    static let paddingRange: ClosedRange<Double> = 0...20
    /// Plain text, or an intelligent component whose text comes from iOS (date, weather).
    var kind: TextKind
    /// Settings of a weather component; `nil` for other kinds.
    var weather: WeatherOptions?
    /// How a date component writes the date; `nil` = the original "Monday, 21 December".
    var dateFormat: DateTextFormat?
    /// Settings of a calendar component; `nil` for other kinds.
    var calendar: CalendarOptions?
    /// Settings of a news component; `nil` for other kinds.
    var news: NewsOptions?
    /// See `WidgetGuides.gridVersion`.
    var gridVersion = WidgetGuides.gridVersion

    init(
        id: UUID, name: String, text: String, width: Int, height: Int, font: WidgetFontStyle,
        textSize: Double, colorHex: String, isBold: Bool, isItalic: Bool, alignment: TextAlignmentOption,
        kind: TextKind = .text, weather: WeatherOptions? = nil, dateFormat: DateTextFormat? = nil,
        calendar: CalendarOptions? = nil, lineSpacing: Double = 0, showsBorder: Bool = false, isLight: Bool = false,
        horizontalPadding: Double = 0, verticalPadding: Double = 0, news: NewsOptions? = nil,
        verticalAlignment: TextVerticalAlignment = .center
    ) {
        self.id = id
        self.name = name
        self.text = text
        self.width = width
        self.height = height
        self.font = font
        self.textSize = textSize
        self.colorHex = colorHex
        self.isBold = isBold
        self.isItalic = isItalic
        self.alignment = alignment
        self.kind = kind
        self.weather = weather
        self.dateFormat = dateFormat
        self.calendar = calendar
        self.lineSpacing = lineSpacing
        self.showsBorder = showsBorder
        self.isLight = isLight
        self.horizontalPadding = horizontalPadding
        self.verticalPadding = verticalPadding
        self.news = news
        self.verticalAlignment = verticalAlignment
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, text, width, height, font, textSize, colorHex, isBold, isItalic, alignment, kind, weather, dateFormat, calendar, gridVersion, lineSpacing, showsBorder, isLight, horizontalPadding, verticalPadding, news, verticalAlignment
    }

    /// Tolerates files written before intelligent components existed.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        text = try c.decode(String.self, forKey: .text)
        width = try c.decode(Int.self, forKey: .width)
        height = try c.decode(Int.self, forKey: .height)
        font = try c.decode(WidgetFontStyle.self, forKey: .font)
        textSize = try c.decode(Double.self, forKey: .textSize)
        colorHex = try c.decode(String.self, forKey: .colorHex)
        isBold = try c.decode(Bool.self, forKey: .isBold)
        isItalic = try c.decode(Bool.self, forKey: .isItalic)
        alignment = try c.decode(TextAlignmentOption.self, forKey: .alignment)
        kind = (try? c.decodeIfPresent(TextKind.self, forKey: .kind)) ?? .text
        weather = try? c.decodeIfPresent(WeatherOptions.self, forKey: .weather)
        dateFormat = try? c.decodeIfPresent(DateTextFormat.self, forKey: .dateFormat)
        calendar = try? c.decodeIfPresent(CalendarOptions.self, forKey: .calendar)
        news = try? c.decodeIfPresent(NewsOptions.self, forKey: .news)
        lineSpacing = (try? c.decodeIfPresent(Double.self, forKey: .lineSpacing)) ?? 0
        showsBorder = (try? c.decodeIfPresent(Bool.self, forKey: .showsBorder)) ?? false
        isLight = (try? c.decodeIfPresent(Bool.self, forKey: .isLight)) ?? false
        horizontalPadding = (try? c.decodeIfPresent(Double.self, forKey: .horizontalPadding)) ?? 0
        verticalPadding = (try? c.decodeIfPresent(Double.self, forKey: .verticalPadding)) ?? 0
        verticalAlignment = (try? c.decodeIfPresent(TextVerticalAlignment.self, forKey: .verticalAlignment)) ?? .center
        // Written for the 8 × 4 grid: twice the cells on the 16 × 8 grid.
        if GridMigration.needsMigration(try c.decodeIfPresent(Int.self, forKey: .gridVersion)) {
            width = GridMigration.size(width)
            height = GridMigration.size(height)
        }
        gridVersion = WidgetGuides.gridVersion
    }

    var style: TextStyle {
        TextStyle(text: text, font: font, textSize: textSize, colorHex: colorHex,
                  isBold: isBold, isLight: isLight, isItalic: isItalic, alignment: alignment, lineSpacing: lineSpacing)
    }

    /// The style with the text that is shown at `date`.
    func style(at date: Date) -> TextStyle {
        var style = style
        style.text = kind == .date
            ? (dateFormat ?? .weekdayDayMonth).text(for: date)
            : kind.text(custom: text, at: date)
        return style
    }
}

/// What a text component shows.
enum TextKind: String, Codable, CaseIterable, Identifiable, Sendable {
    /// The text the user typed.
    case text
    /// Today's date, e.g. "Monday, 21 December" (in the iPhone's language).
    case date
    /// The weather from Open-Meteo, e.g. "10 °C, rainy" with an icon.
    case weather
    /// Upcoming calendar events, one per line ("Fri 14:00 Dentist").
    case calendar
    /// The top headlines of tagesschau.de, one per line.
    case news

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .text: "Text"
        case .date: "Date"
        case .weather: "Weather"
        case .calendar: "Calendar"
        case .news: "News"
        }
    }

    /// Intelligent components get their text from iOS.
    var isIntelligent: Bool { self != .text }

    func text(custom: String, at date: Date, locale: Locale = .current) -> String {
        switch self {
        case .text: custom
        case .date: Self.dateText(date, locale: locale)
        // Drawn by `WeatherTileContent`, which needs the forecast.
        case .weather, .calendar, .news: custom
        }
    }

    /// The original date format, "Monday, 21 December".
    static func dateText(_ date: Date, locale: Locale = .current) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(locale))
    }
}

enum TextSnapshotStorage {
    static let fileName = "texts.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [TextSnapshot] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([TextSnapshot].self, from: data)) ?? []
    }

    static func save(_ texts: [TextSnapshot], to url: URL = defaultURL) throws {
        try JSONEncoder().encode(texts).write(to: url, options: .atomic)
    }
}

/// A text component as drawn in a widget tile: styled, aligned, cut off with "…" when too long.
struct TextTileView: View {
    let text: TextSnapshot
    /// Dashed container outline (editor only).
    var showsOutline = false
    /// The moment shown, for intelligent components such as the date.
    var date: Date = .now
    @Environment(\.widgetTextScale) private var textScale
    @Environment(\.opensLinks) private var opensLinks

    private var border: Double { text.showsBorder ? 4 : 0 }

    var body: some View {
        // On the home screen, a calendar tile opens Apple's Calendar at today (medium and large
        // widgets; iOS allows no links in small ones, where a tap opens the app).
        if opensLinks, text.kind == .calendar, let url = CalendarLink.url(for: date) {
            Link(destination: url) { tile.contentShape(.rect) }
        } else {
            tile
        }
    }

    private var tile: some View {
        // Content that fits keeps the chosen alignment (left/center/right, top/center/bottom). Content that is
        // taller than the tile, such as a long calendar, starts at the top and is cut off at
        // the bottom, so its first lines stay readable.
        ViewThatFits(in: .vertical) {
            content
            content
                .frame(minHeight: 0, maxHeight: .infinity,
                       alignment: Alignment(horizontal: text.alignment.frameAlignment.horizontal, vertical: .top))
        }
            // minWidth/minHeight 0: never larger than the tile, even if the lines need more room
            // (otherwise the frame grows to its content and spills over neighbors and the editor).
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity,
                   alignment: Alignment(horizontal: text.alignment.horizontalAlignment, vertical: text.verticalAlignment.alignment))
            // The inner padding, plus 4 pt with a border so the text never touches the line.
            // Around the whole content area, so the gap is the same whatever the alignment.
            .padding(.horizontal, (text.horizontalPadding + border) * textScale)
            .padding(.vertical, (text.verticalPadding + border) * textScale)
            .clipped()
            .tileBorder(text.showsBorder)
            .overlay {
                if showsOutline {
                    Rectangle()
                        .stroke(Color.gray.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        .accessibilityHidden(true)
                }
            }
    }

    private var content: some View {
        Group {
            if text.kind == .weather {
                WeatherTileContent(text: text, date: date)
            } else if text.kind == .calendar {
                CalendarTileContent(text: text, date: date)
            } else if text.kind == .news {
                NewsTileContent(text: text)
            } else {
                StyledText(style: text.style(at: date))
            }
        }
        .padding(2)
    }
}

/// Everything widget tiles can show, by id: habits and text components.
struct WidgetComponents: Equatable, Sendable {
    var habits: [UUID: HabitSnapshot] = [:]
    var texts: [UUID: TextSnapshot] = [:]
    /// When each habit was last marked done.
    var lastDone: [UUID: Date] = [:]
    /// The moment the status is shown for (a widget timeline entry's date, or now in the app).
    var date: Date = .now
    /// Cached forecasts by `WeatherLocation.key`.
    var weather: [String: WeatherForecast] = [:]
    /// GitHub contribution statuses by normalized username.
    var github: [String: GitHubStatus] = [:]
    /// Duolingo streaks by `DuolingoStreak.key`.
    var duolingo: [String: DuolingoStatus] = [:]
    /// Calendar events from today to the end of the day after tomorrow (all calendars).
    var events: [CalendarEvent] = []
    /// Without access there are no events, but that doesn't mean nothing is coming up.
    var hasCalendarAccess = true
    /// The last top headlines (news components).
    var news = NewsStatus()

    /// Whether the habit `id` is done at `date`. Texts have no status.
    func isDone(_ id: UUID) -> Bool {
        guard let habit = habits[id] else { return false }
        if let username = habit.githubUsername, habit.isGitHub {
            return github[GitHubContributions.normalized(username)]?.didContribute(on: date) ?? false
        }
        if let username = habit.duolingoUsername, habit.isDuolingo {
            return duolingo[DuolingoStreak.key(username)]?.didPractice(on: date) ?? false
        }
        return habit.isDone(lastDone: lastDone[id], at: date)
    }

    /// The tile size in grid cells, or `nil` if the component was deleted.
    func size(of id: UUID) -> (width: Int, height: Int)? {
        if let habit = habits[id] { return (habit.width, habit.height) }
        if let text = texts[id] { return (text.width, text.height) }
        return nil
    }

    func contains(_ id: UUID) -> Bool { size(of: id) != nil }

    /// What the app last saved to the App Group (used by the widget extension).
    static func loadSaved(at date: Date = .now) -> WidgetComponents {
        WidgetComponents(
            habits: HabitSnapshotStorage.load().byID, texts: TextSnapshotStorage.load().byID,
            lastDone: HabitStatusStorage.load(), date: date, weather: WeatherStorage.load(),
            github: GitHubStatusStorage.load(), duolingo: DuolingoStatusStorage.load(),
            events: CalendarReader.events(at: date), hasCalendarAccess: CalendarReader.hasAccess,
            news: NewsStorage.load()
        )
    }

    /// The upcoming moments the given components change on their own, earliest first, without
    /// duplicates: habit status resets, and midnight for date components.
    func upcomingResets(of ids: [UUID], after date: Date, limit: Int, calendar: Calendar = .current) -> [Date] {
        var moments = Set(ids.compactMap { habits[$0]?.nextReset(after: date) })
        if ids.contains(where: { texts[$0]?.kind == .date }),
           let midnight = calendar.nextDate(after: date, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) {
            moments.insert(midnight)
        }
        return Array(moments.sorted().prefix(limit))
    }
}

extension [TextSnapshot] {
    var byID: [UUID: TextSnapshot] {
        Dictionary(map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }
}

/// One placed component, drawn the right way for its kind.
struct ComponentTileView: View {
    let id: UUID
    let components: WidgetComponents
    var showsOutline = false

    var body: some View {
        if let habit = components.habits[id] {
            HabitTileView(habit: habit, showsOutline: showsOutline, isDone: components.isDone(id))
        } else if let text = components.texts[id] {
            TextTileView(text: text, showsOutline: showsOutline, date: components.date)
        }
    }
}

private struct WidgetComponentsKey: EnvironmentKey {
    static let defaultValue = WidgetComponents()
}

extension EnvironmentValues {
    /// The habits and text components that widget tiles can show.
    var widgetComponents: WidgetComponents {
        get { self[WidgetComponentsKey.self] }
        set { self[WidgetComponentsKey.self] = newValue }
    }
}

/// How a date component writes the date. Day and month names follow the iPhone's language;
/// the numeric formats are fixed (day.month.year).
enum DateTextFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    case weekdayDayMonth          // Monday, 21 December
    case weekdayDayMonthYear      // Monday, 21 December 2026
    case shortWeekdayNumeric      // Mon, 21.12.26
    case shortWeekdayDayMonth     // Mon, 21 Dec
    case numeric                  // 21.12.26
    case numericFullYear          // 21.12.2026
    case dayMonth                 // 21 December
    case shortDayMonth            // 21 Dec
    case weekday                  // Monday
    case shortWeekday             // Mon
    case iso                      // 2026-12-21
    case weekNumber               // Week 52 / KW 52

    var id: String { rawValue }

    func text(for date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        switch self {
        case .weekdayDayMonth:
            return date.formatted(Date.FormatStyle(locale: locale, timeZone: timeZone).weekday(.wide).day().month(.wide))
        case .weekdayDayMonthYear:
            return date.formatted(Date.FormatStyle(locale: locale, timeZone: timeZone).weekday(.wide).day().month(.wide).year())
        case .shortWeekdayDayMonth:
            return date.formatted(Date.FormatStyle(locale: locale, timeZone: timeZone).weekday(.abbreviated).day().month(.abbreviated))
        case .dayMonth:
            return date.formatted(Date.FormatStyle(locale: locale, timeZone: timeZone).day().month(.wide))
        case .shortDayMonth:
            return date.formatted(Date.FormatStyle(locale: locale, timeZone: timeZone).day().month(.abbreviated))
        case .shortWeekdayNumeric: return pattern("EEE, dd.MM.yy", date, locale, timeZone)
        case .numeric: return pattern("dd.MM.yy", date, locale, timeZone)
        case .numericFullYear: return pattern("dd.MM.yyyy", date, locale, timeZone)
        case .weekday: return pattern("EEEE", date, locale, timeZone)
        case .shortWeekday: return pattern("EEE", date, locale, timeZone)
        case .iso: return pattern("yyyy-MM-dd", date, locale, timeZone)
        case .weekNumber:
            var calendar = Calendar(identifier: .iso8601)
            calendar.timeZone = timeZone
            let week = calendar.component(.weekOfYear, from: date)
            return locale.language.languageCode?.identifier == "de" ? "KW \(week)" : "Week \(week)"
        }
    }

    private func pattern(_ format: String, _ date: Date, _ locale: Locale, _ timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = format
        return formatter.string(from: date)
    }
}
