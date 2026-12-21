import CoreGraphics
import Foundation
import SwiftData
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
        #expect(cell == CGSize(width: 306.0 / 8, height: 126.0 / 4))
    }
}

/// Margin "None" zooms the grid, and text zooms by the same factor.
struct WidgetTextScaleTests {
    @Test func standardMarginKeepsTextSize() {
        #expect(WidgetMetrics.textScale(for: .standard, widgetSize: CGSize(width: 338, height: 158)) == 1)
    }

    @Test func noMarginGrowsTextLikeTheGrid() {
        let scale = WidgetMetrics.textScale(for: .none, widgetSize: CGSize(width: 338, height: 158))
        #expect(abs(scale - 338.0 / 306.0) < 0.0001)
        // A cell with margin None is exactly `scale` times as wide as a standard one.
        let standard = WidgetMetrics.cellSize(widgetSize: CGSize(width: 338, height: 158))
        let none = WidgetMetrics.cellSize(widgetSize: CGSize(width: 338, height: 158), margin: 0)
        #expect(abs(none.width / standard.width - scale) < 0.0001)
    }

    @Test func emptySizeDoesNotScale() {
        #expect(WidgetMetrics.textScale(widgetWidth: 0, standardMargins: 32) == 1)
    }
}
