import Foundation
import SwiftData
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
