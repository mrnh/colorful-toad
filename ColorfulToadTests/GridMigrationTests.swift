import Foundation
import SwiftData
import Testing
@testable import ColorfulToad

/// 0.23.0: the 8 × 4 grid became 16 × 8. Old data doubles, so nothing moves or changes size.
@MainActor
struct GridMigrationTests {
    @Test func oldDesignTilesMoveToTheSamePlace() throws {
        let tile = UUID()
        let json = """
        {"id":"\(UUID())","name":"Old","tiles":[{"id":"\(tile)","habitID":"\(UUID())","column":6,"row":1}]}
        """
        let design = try JSONDecoder().decode(WidgetDesign.self, from: Data(json.utf8))
        // Column 7 → 13 and row 2 → 3, counted from 1.
        #expect(design.tiles.first?.column == 12)
        #expect(design.tiles.first?.row == 2)
        #expect(design.gridVersion == 2)
        // Saved again, it is not converted a second time.
        let again = try JSONDecoder().decode(WidgetDesign.self, from: JSONEncoder().encode(design))
        #expect(again.tiles == design.tiles)
    }

    @Test func oldSnapshotsDoubleTheirSize() throws {
        let habitJSON = """
        {"id":"\(UUID())","title":"H","iconName":"star.fill","shapeName":"circle","colorHex":"#34C759",
         "width":2,"height":1,"shapeWidth":1.5,"shapeHeight":0.5}
        """
        let habit = try JSONDecoder().decode(HabitSnapshot.self, from: Data(habitJSON.utf8))
        #expect(habit.width == 4 && habit.height == 2)
        #expect(habit.shapeWidth == 3 && habit.shapeHeight == 1)
        let again = try JSONDecoder().decode(HabitSnapshot.self, from: JSONEncoder().encode(habit))
        #expect(again.width == 4 && again.shapeWidth == 3)

        let textJSON = """
        {"id":"\(UUID())","name":"T","text":"Hi","width":3,"height":1,"font":"standard","textSize":17,
         "colorHex":"","isBold":false,"isItalic":false,"alignment":"leading"}
        """
        let text = try JSONDecoder().decode(TextSnapshot.self, from: Data(textJSON.utf8))
        #expect(text.width == 6 && text.height == 2)
        let textAgain = try JSONDecoder().decode(TextSnapshot.self, from: JSONEncoder().encode(text))
        #expect(textAgain.width == 6)
    }

    @Test func savedComponentsDoubleOnce() throws {
        let container = try ModelContainer(for: ListEntry.self, TextComponent.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let entry = ListEntry(title: "H", sortIndex: 0)
        entry.containerSize = EntryContainerSize(width: 2, height: 1)
        entry.shapeWidth = 1.5
        let text = TextComponent(name: "T", text: "Hi", sortIndex: 0)
        text.size = EntryContainerSize(width: 3, height: 1)
        context.insert(entry)
        context.insert(text)
        try context.save()

        let defaults = UserDefaults(suiteName: "GridMigrationTests-\(UUID())")!
        GridSizeMigration.migrateIfNeeded(context: context, defaults: defaults)
        #expect(entry.containerSize == EntryContainerSize(width: 4, height: 2))
        #expect(entry.shapeWidth == 3)
        #expect(text.size == EntryContainerSize(width: 6, height: 2))
        // A second launch changes nothing.
        GridSizeMigration.migrateIfNeeded(context: context, defaults: defaults)
        #expect(entry.containerSize == EntryContainerSize(width: 4, height: 2))
    }
}
