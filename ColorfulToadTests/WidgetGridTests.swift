import Foundation
import SwiftData
import Testing
@testable import ColorfulToad

struct WidgetGridTests {
    typealias Area = WidgetGridLayout.Area

    private func habit(width: Int, height: Int) -> HabitSnapshot {
        HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                      colorHex: "#34C759", width: width, height: height)
    }

    private func cell(_ point: CGPoint, _ size: CGSize) -> [Int] {
        let cell = WidgetGridLayout.cell(at: point, in: size)
        return [cell.column, cell.row]
    }

    @Test func cellUnderPointSnapsToGridAndClamps() {
        let size = CGSize(width: 320, height: 120) // cells 40 × 30
        #expect(cell(CGPoint(x: 0, y: 0), size) == [0, 0])
        #expect(cell(CGPoint(x: 85, y: 61), size) == [2, 2])
        #expect(cell(CGPoint(x: 999, y: 999), size) == [7, 3])
        #expect(cell(CGPoint(x: -5, y: -5), size) == [0, 0])
    }

    @Test func frameCoversItsCells() {
        let frame = WidgetGridLayout.frame(of: Area(column: 2, row: 1, width: 3, height: 2),
                                           in: CGSize(width: 320, height: 120))
        #expect(frame == CGRect(x: 80, y: 30, width: 120, height: 60))
    }

    @Test func outOfBoundsAreasCannotBePlaced() {
        #expect(WidgetGridLayout.canPlace(Area(column: 6, row: 2, width: 2, height: 2), avoiding: []))
        #expect(!WidgetGridLayout.canPlace(Area(column: 7, row: 0, width: 2, height: 1), avoiding: []))
        #expect(!WidgetGridLayout.canPlace(Area(column: 0, row: 3, width: 1, height: 2), avoiding: []))
    }

    @Test func overlappingAreasCannotBePlaced() {
        let placed = [Area(column: 2, row: 1, width: 2, height: 2)]
        #expect(!WidgetGridLayout.canPlace(Area(column: 3, row: 2, width: 1, height: 1), avoiding: placed))
        // Touching edges is fine.
        #expect(WidgetGridLayout.canPlace(Area(column: 4, row: 1, width: 2, height: 2), avoiding: placed))
        #expect(WidgetGridLayout.canPlace(Area(column: 2, row: 3, width: 2, height: 1), avoiding: placed))
    }

    @Test func areasSkipDeletedHabitsAndTheMovedTile() {
        let big = habit(width: 2, height: 2)
        let kept = WidgetTile(habitID: big.id, column: 0, row: 0)
        let moved = WidgetTile(habitID: big.id, column: 4, row: 0)
        let orphan = WidgetTile(habitID: UUID(), column: 6, row: 2)
        let areas = WidgetGridLayout.areas(of: [kept, moved, orphan], habits: [big.id: big], ignoring: moved.id)
        #expect(areas == [Area(column: 0, row: 0, width: 2, height: 2)])
    }

    @Test func habitSnapshotsRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("habits-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let habits = [habit(width: 3, height: 1), habit(width: 1, height: 4)]
        try HabitSnapshotStorage.save(habits, to: url)
        #expect(HabitSnapshotStorage.load(from: url) == habits)
        #expect(HabitSnapshotStorage.load(from: url.appendingPathExtension("missing")).isEmpty)
    }

    @MainActor @Test func duplicateHabitIDsAreRepaired() throws {
        let container = try ModelContainer(for: ListEntry.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let a = ListEntry(title: "A", sortIndex: 0)
        let b = ListEntry(title: "B", sortIndex: 1)
        container.mainContext.insert(a)
        container.mainContext.insert(b)
        #expect(!EntryOrdering.ensureUniqueHabitIDs([a, b]))
        b.habitID = a.habitID
        #expect(EntryOrdering.ensureUniqueHabitIDs([a, b]))
        #expect(a.habitID != b.habitID)
    }

    @MainActor @Test func snapshotCarriesTheEntrysLook() {
        let entry = ListEntry(title: "Read", sortIndex: 0)
        entry.containerWidth = 3
        entry.containerHeight = 2
        let snapshot = entry.snapshot
        #expect(snapshot.id == entry.habitID)
        #expect(snapshot.title == "Read")
        #expect(snapshot.width == 3 && snapshot.height == 2)
    }
}
