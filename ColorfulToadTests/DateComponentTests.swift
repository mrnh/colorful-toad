import CoreGraphics
import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import ColorfulToad

/// The Date component: a text component whose text is today's date, in the phone's language.
struct DateComponentTests {
    /// Monday, 21 December 2026, noon UTC: the same day in nearly every time zone.
    let monday = Date(timeIntervalSince1970: 1_797_854_400)

    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func snapshot(kind: TextKind, text: String = "Hello") -> TextSnapshot {
        TextSnapshot(
            id: UUID(), name: "Test", text: text, width: 2, height: 1, font: .standard, textSize: 12,
            colorHex: "", isBold: false, isItalic: false, alignment: .leading, kind: kind
        )
    }

    @Test func dateTextHasWeekdayDayAndMonth() {
        #expect(utc.component(.weekday, from: monday) == 2)
        let english = TextKind.dateText(monday, locale: Locale(identifier: "en_US"))
        #expect(english.contains("Monday"))
        #expect(english.contains("December"))
        #expect(english.contains("21"))
        #expect(!english.contains("2026"))
        let german = TextKind.dateText(monday, locale: Locale(identifier: "de_DE"))
        #expect(german.contains("Montag"))
        #expect(german.contains("Dezember"))
    }

    @Test func dateComponentIgnoresItsStoredText() {
        let date = snapshot(kind: .date)
        #expect(date.style(at: monday).text == TextKind.dateText(monday))
        #expect(snapshot(kind: .text).style(at: monday).text == "Hello")
    }

    @Test func oldSnapshotsWithoutKindArePlainTexts() throws {
        let encoded = try JSONEncoder().encode([snapshot(kind: .date)])
        var objects = try #require(JSONSerialization.jsonObject(with: encoded) as? [[String: Any]])
        objects[0].removeValue(forKey: "kind")
        let old = try JSONSerialization.data(withJSONObject: objects)
        let decoded = try JSONDecoder().decode([TextSnapshot].self, from: old)
        #expect(decoded.first?.kind == .text)
        // And the kind survives a round trip.
        #expect(try JSONDecoder().decode([TextSnapshot].self, from: encoded).first?.kind == .date)
    }

    @Test func widgetRefreshesAtMidnightOnlyWithADate() {
        let date = snapshot(kind: .date)
        let text = snapshot(kind: .text)
        let components = WidgetComponents(habits: [:], texts: [date, text].byID, lastDone: [:], date: monday)
        let withDate = components.upcomingResets(of: [date.id, text.id], after: monday, limit: 5, calendar: utc)
        #expect(withDate == [utc.startOfDay(for: monday.addingTimeInterval(86_400))])
        #expect(components.upcomingResets(of: [text.id], after: monday, limit: 5, calendar: utc).isEmpty)
    }

    @MainActor
    @Test func componentKeepsKindInSnapshotAndDuplicate() throws {
        let container = try ModelContainer(for: TextComponent.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let component = TextComponent(name: "Date", text: "", sortIndex: 0)
        #expect(component.kind == .text)
        component.kind = .date
        container.mainContext.insert(component)
        #expect(component.snapshot.kind == .date)
        #expect(EntryOrdering.makeDuplicate(of: component, in: [component]).kind == .date)
    }
}

/// Previews use the medium widget size the widget extension reported.
struct WidgetMetricsTests {
    private func freshDefaults() -> UserDefaults {
        let name = "WidgetMetricsTests-\(UUID().uuidString)"
        return UserDefaults(suiteName: name)!
    }

    @Test func fallsBackToSixPointOneInchSize() {
        #expect(WidgetMetrics.mediumSize(from: freshDefaults()) == CGSize(width: 338, height: 158))
    }

    @Test func usesReportedSizeAndIgnoresEmptyOnes() {
        let defaults = freshDefaults()
        WidgetMetrics.saveMediumSize(CGSize(width: 364, height: 170), to: defaults)
        WidgetMetrics.saveMediumSize(.zero, to: defaults)
        #expect(WidgetMetrics.mediumSize(from: defaults) == CGSize(width: 364, height: 170))
    }

    @Test func cellIsContentAreaDividedByGrid() {
        let cell = WidgetMetrics.cellSize(widgetSize: CGSize(width: 338, height: 158))
        #expect(cell == CGSize(width: 306.0 / 20, height: 126.0 / 8))
    }
}

/// Margin "None" zooms the standard grid evenly until it reaches the first edges.
struct WidgetZoomTests {
    let widget = CGSize(width: 338, height: 158)

    @Test func standardMarginDoesNotZoom() {
        #expect(WidgetMetrics.textScale(for: .standard, widgetSize: widget) == 1)
        #expect(WidgetMetrics.gridInsets(for: .standard, widgetSize: widget) == WidgetMetrics.insets(16))
    }

    @Test func noMarginZoomsUntilLeftAndRightEdges() {
        let zoom = WidgetMetrics.textScale(for: .none, widgetSize: widget)
        #expect(abs(zoom - 338.0 / 306.0) < 0.0001)
        let insets = WidgetMetrics.gridInsets(for: .none, widgetSize: widget)
        #expect(insets.leading == 0 && insets.trailing == 0)
        // The grid keeps the standard aspect ratio: 306 × 126 grown by `zoom`.
        let gridHeight = widget.height - insets.top - insets.bottom
        #expect(abs(gridHeight - 126 * zoom) < 0.0001)
        #expect(insets.top > 0 && abs(insets.top - insets.bottom) < 0.0001)
    }

    @Test func tallWidgetZoomsUntilTopAndBottom() {
        let margins = WidgetMetrics.insets(10)
        let tall = WidgetMetrics.noMarginInsets(widgetSize: CGSize(width: 100, height: 300), standardMargins: margins)
        #expect(tall.top == 0 && tall.leading > 0)
        let wide = WidgetMetrics.noMarginInsets(widgetSize: CGSize(width: 300, height: 100), standardMargins: margins)
        #expect(wide.leading == 0 && wide.top > 0)
    }

    @Test func emptySizeDoesNotZoom() {
        #expect(WidgetMetrics.zoom(widgetSize: .zero, standardMargins: WidgetMetrics.insets(16)) == 1)
    }
}

/// The Date component's text formats (Tuesday, 22 December 2026, noon UTC).
struct DateTextFormatTests {
    let tuesday = Date(timeIntervalSince1970: 1_797_940_800)
    let utc = TimeZone(identifier: "UTC")!
    let english = Locale(identifier: "en_US")

    private func text(_ format: DateTextFormat, _ locale: Locale? = nil) -> String {
        format.text(for: tuesday, locale: locale ?? english, timeZone: utc)
    }

    @Test func numericFormats() {
        #expect(text(.shortWeekdayNumeric) == "Tue, 22.12.26")
        #expect(text(.numeric) == "22.12.26")
        #expect(text(.numericFullYear) == "22.12.2026")
        #expect(text(.iso) == "2026-12-22")
    }

    @Test func namesFollowTheLanguage() {
        #expect(text(.weekday) == "Tuesday")
        #expect(text(.shortWeekday) == "Tue")
        #expect(text(.weekday, Locale(identifier: "de_DE")) == "Dienstag")
        #expect(text(.weekNumber) == "Week 52")
        #expect(text(.weekNumber, Locale(identifier: "de_DE")) == "KW 52")
        #expect(text(.weekdayDayMonthYear).contains("2026"))
        #expect(text(.dayMonth).contains("December") && !text(.dayMonth).contains("Tuesday"))
    }

    @Test func everyFormatHasText() {
        for format in DateTextFormat.allCases {
            #expect(!text(format).isEmpty)
        }
    }

    @Test func snapshotUsesItsFormat() throws {
        let snapshot = TextSnapshot(
            id: UUID(), name: "Date", text: "", width: 4, height: 2, font: .standard, textSize: 12,
            colorHex: "", isBold: false, isItalic: false, alignment: .leading, kind: .date, dateFormat: .iso
        )
        let decoded = try JSONDecoder().decode(TextSnapshot.self, from: JSONEncoder().encode(snapshot))
        #expect(decoded.dateFormat == .iso)
        // Older date components without a format keep "Monday, 21 December".
        var old = snapshot
        old.dateFormat = nil
        #expect(old.style(at: tuesday).text == DateTextFormat.weekdayDayMonth.text(for: tuesday))
    }
}
