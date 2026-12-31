import Foundation
import SwiftData

/// A text component: a styled piece of text that can be placed on widgets.
/// Stored locally with SwiftData, like habits.
@Model
final class TextComponent {
    /// Stable id that widget tiles use to refer to this text.
    var componentID: UUID = UUID()
    /// Shown in lists only.
    var name: String = ""
    /// Shown in the widget.
    var text: String = ""
    /// Position in the Text list, 0 at the top.
    var sortIndex: Int = 0
    var createdAt: Date = Date.now
    /// Tile size in widget grid cells.
    var width: Int = 2
    var height: Int = 1
    /// Raw value of `WidgetFontStyle`.
    var fontName: String = WidgetFontStyle.standard.rawValue
    var textSize: Double = TextSnapshot.defaultTextSize
    /// "#RRGGBB", or empty for the system text color.
    var colorHex: String = ""
    var isBold: Bool = false
    /// See `TextStyle.isLight`.
    var isLight: Bool = false
    var isItalic: Bool = false
    /// See `TextStyle.lineSpacing`.
    var lineSpacing: Double = 0
    /// A thin border around the tile (see `TextSnapshot.showsBorder`).
    var showsBorder: Bool = false
    /// See `TextSnapshot.horizontalPadding`.
    var horizontalPadding: Double = 0
    var verticalPadding: Double = 0
    /// Raw value of `TextVerticalAlignment`.
    var verticalAlignmentName: String = TextVerticalAlignment.center.rawValue
    /// Raw value of `TextAlignmentOption`.
    var alignmentName: String = TextAlignmentOption.leading.rawValue
    /// Raw value of `TextKind`: plain text, or an intelligent component such as the date.
    var kindName: String = TextKind.text.rawValue
    /// Settings of a weather component as JSON (`WeatherOptions`); empty for other kinds.
    var weatherJSON: String = ""
    /// Raw value of `DateTextFormat` for date components; empty = the original format.
    var dateFormatName: String = ""
    /// Settings of a calendar component as JSON (`CalendarOptions`); empty for other kinds.
    var calendarJSON: String = ""
    /// Settings of a news component as JSON (`NewsOptions`); empty for other kinds.
    var newsJSON: String = ""

    var kind: TextKind {
        get { TextKind(rawValue: kindName) ?? .text }
        set { kindName = newValue.rawValue }
    }

    var dateFormat: DateTextFormat {
        get { DateTextFormat(rawValue: dateFormatName) ?? .weekdayDayMonth }
        set { dateFormatName = newValue.rawValue }
    }

    var calendar: CalendarOptions {
        get { CalendarOptions.decoded(from: calendarJSON) }
        set { calendarJSON = newValue.json }
    }

    var news: NewsOptions {
        get { NewsOptions.decoded(from: newsJSON) }
        set { newsJSON = newValue.json }
    }

    var weather: WeatherOptions {
        get { WeatherOptions.decoded(from: weatherJSON) }
        set { weatherJSON = newValue.json }
    }

    init(name: String, text: String, sortIndex: Int, createdAt: Date = .now) {
        self.componentID = UUID()
        self.name = name
        self.text = text
        self.sortIndex = sortIndex
        self.createdAt = createdAt
    }

    var font: WidgetFontStyle {
        get { WidgetFontStyle(rawValue: fontName) ?? .standard }
        set { fontName = newValue.rawValue }
    }

    var verticalAlignment: TextVerticalAlignment {
        get { TextVerticalAlignment(rawValue: verticalAlignmentName) ?? .center }
        set { verticalAlignmentName = newValue.rawValue }
    }

    var alignment: TextAlignmentOption {
        get { TextAlignmentOption(rawValue: alignmentName) ?? .leading }
        set { alignmentName = newValue.rawValue }
    }

    var size: EntryContainerSize {
        get { EntryContainerSize(width: width, height: height) }
        set {
            width = newValue.width
            height = newValue.height
        }
    }

    /// The text and its look, as edited in the Text style sections.
    var style: TextStyle {
        get {
            TextStyle(text: text, font: font, textSize: textSize, colorHex: colorHex,
                      isBold: isBold, isLight: isLight, isItalic: isItalic, alignment: alignment, lineSpacing: lineSpacing)
        }
        set {
            text = newValue.text
            font = newValue.font
            textSize = newValue.textSize
            colorHex = newValue.colorHex
            isBold = newValue.isBold
            isLight = newValue.isLight
            isItalic = newValue.isItalic
            alignment = newValue.alignment
            lineSpacing = newValue.lineSpacing
        }
    }

    /// What widgets need to draw this text.
    var snapshot: TextSnapshot {
        TextSnapshot(
            id: componentID, name: name, text: text, width: size.width, height: size.height,
            font: font, textSize: textSize, colorHex: colorHex,
            isBold: isBold, isItalic: isItalic, alignment: alignment, kind: kind,
            weather: kind == .weather ? weather : nil,
            dateFormat: kind == .date ? dateFormat : nil,
            calendar: kind == .calendar ? calendar : nil,
            lineSpacing: lineSpacing, showsBorder: showsBorder, isLight: isLight,
            horizontalPadding: horizontalPadding, verticalPadding: verticalPadding,
            news: kind == .news ? news : nil, verticalAlignment: verticalAlignment
        )
    }

    /// Copies the look and content of `other` (not its id, name or position).
    func copyStyle(from other: TextComponent) {
        text = other.text
        width = other.width
        height = other.height
        fontName = other.fontName
        textSize = other.textSize
        colorHex = other.colorHex
        isBold = other.isBold
        isLight = other.isLight
        isItalic = other.isItalic
        lineSpacing = other.lineSpacing
        showsBorder = other.showsBorder
        horizontalPadding = other.horizontalPadding
        verticalPadding = other.verticalPadding
        verticalAlignmentName = other.verticalAlignmentName
        alignmentName = other.alignmentName
        kindName = other.kindName
        weatherJSON = other.weatherJSON
        dateFormatName = other.dateFormatName
        calendarJSON = other.calendarJSON
        newsJSON = other.newsJSON
    }
}
