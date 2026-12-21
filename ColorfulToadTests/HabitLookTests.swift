import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import ColorfulToad

@MainActor
struct HabitLookTests {
    let container: ModelContainer

    init() throws {
        container = try ModelContainer(
            for: ListEntry.self, TextComponent.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test func newHabitHasDefaultLookAndNoText() {
        let entry = ListEntry(title: "Read", sortIndex: 0)
        let snapshot = entry.snapshot
        #expect(snapshot.iconColorHex == "#FFFFFF")
        #expect(snapshot.shapeScale == 0.8)
        #expect(snapshot.iconScale == 1)
        #expect(snapshot.label == nil)
    }

    @Test func textStartsAsTextAndShowsOnlyWhenSwitchedOn() {
        let entry = ListEntry(title: "Read", sortIndex: 0)
        #expect(entry.textStyle.text == "Text")
        entry.showsText = true
        entry.textPosition = .top
        var style = entry.textStyle
        style.text = "Pages"
        style.isItalic = true
        entry.textStyle = style
        #expect(entry.snapshot.label == HabitLabel(position: .top, style: style))
        entry.showsText = false
        #expect(entry.snapshot.label == nil)
    }

    @Test func duplicateKeepsTheLook() {
        let entry = ListEntry(title: "Read", sortIndex: 0)
        container.mainContext.insert(entry)
        entry.iconColorHex = "#000000"
        entry.shapeScale = 1.4
        entry.iconScale = 0.6
        entry.showsText = true
        entry.textPosition = .center
        let copy = EntryOrdering.makeDuplicate(of: entry, in: [entry])
        #expect(copy.snapshot.iconColorHex == "#000000")
        #expect(copy.snapshot.shapeScale == 1.4 && copy.snapshot.iconScale == 0.6)
        #expect(copy.snapshot.label?.position == .center)
        #expect(copy.habitID != entry.habitID)
    }

    @Test func snapshotsWithoutLookStillDecode() throws {
        let json = ##"{"id":"\##(UUID().uuidString)","title":"Read","iconName":"book.fill","shapeName":"hexagon","colorHex":"#FF9F0A","width":2,"height":1,"resetMinutes":240}"##
        let habit = try JSONDecoder().decode(HabitSnapshot.self, from: Data(json.utf8))
        #expect(habit.resetMinutes == 240)
        #expect(habit.iconColorHex == "#FFFFFF" && habit.shapeScale == 0.8 && habit.iconScale == 1)
        #expect(habit.label == nil)
    }

    @Test func snapshotWithLabelRoundTrips() throws {
        let habit = HabitSnapshot(
            id: UUID(), title: "Read", iconName: "book.fill", shapeName: "circle", colorHex: "#FF9F0A",
            width: 2, height: 2, shapeScale: 1.2, iconScale: 1.3,
            label: HabitLabel(position: .bottom, style: TextStyle(text: "10 pages", font: .serif, isBold: true))
        )
        let decoded = try JSONDecoder().decode(HabitSnapshot.self, from: JSONEncoder().encode(habit))
        #expect(decoded == habit)
    }

    @Test func textComponentStyleRoundTrips() {
        let text = TextComponent(name: "T", text: "Hi", sortIndex: 0)
        let style = TextStyle(text: "Hello", font: .monospaced, textSize: 22, colorHex: "#FF0000",
                              isBold: true, isItalic: true, alignment: .trailing)
        text.style = style
        #expect(text.style == style)
        #expect(text.snapshot.style == style)
    }
}

struct CornerAndCoverTests {
    @Test func oldSnapshotsGetTheDefaultRadiusAndNoCover() throws {
        let json = ##"{"id":"\##(UUID().uuidString)","title":"Read","iconName":"book.fill","shapeName":"square","colorHex":"#FF9F0A","width":2,"height":1,"label":{"position":"top","style":{"text":"Hi","font":"standard","textSize":10,"colorHex":"","isBold":false,"isItalic":false,"alignment":"center"}}}"##
        let habit = try JSONDecoder().decode(HabitSnapshot.self, from: Data(json.utf8))
        #expect(habit.cornerRadius == 10)
        #expect(habit.label?.coversIcon == false)
    }

    @Test func roundedPolygonStaysInsideItsRect() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        for sides in 3...6 {
            let sharp = RegularPolygon(sides: sides).path(in: rect).boundingRect
            let rounded = RegularPolygon(sides: sides, cornerRadius: 40).path(in: rect).boundingRect
            #expect(rect.insetBy(dx: -0.5, dy: -0.5).contains(rounded))
            #expect(rounded.width <= sharp.width + 0.5)
        }
    }

    @Test func accentDefaultsToTheAppColor() {
        #expect(AccentColorSetting.color(for: "") == Color.accentColor)
    }
}

struct ShapeSizingTests {
    let cell = CGSize(width: 38.25, height: 31.5)

    @Test func equalUnitsAreEqualPoints() {
        // 1.5 × 1.5 units must be a true circle/square, so one unit is the shorter cell side.
        #expect(ShapeSizing.unit(cell: cell) == 31.5)
    }

    @Test func automaticSizeIsInHalfStepsAndMatchesTheSteppers() {
        let container = CGSize(width: 2 * cell.width, height: 2 * cell.height) // 2 × 2 component
        let side = ShapeSizing.automaticUnits(shape: .circle, shapeScale: 0.8, container: container, cell: cell)
        #expect(side == 1.5) // 0.8 × 63 pt = 50.4 pt ≈ 1.6 units → 1.5
        let habit = HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 2, height: 2)
        let units = ShapeSizing.units(for: habit, container: container, cell: cell)
        #expect(units.width == 1.5 && units.height == 1.5)
    }

    @Test func maximumFitsTheContainer() {
        #expect(ShapeSizing.maximumUnits(points: 2 * cell.width, cell: cell) == 2.0) // 76.5 / 31.5 = 2.43
        #expect(ShapeSizing.maximumUnits(points: 10, cell: cell) == 0.5)
    }
}
