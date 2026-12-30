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
        let size = CGSize(width: 640, height: 120) // 20 × 8 cells of 32 × 15
        #expect(cell(CGPoint(x: 0, y: 0), size) == [0, 0])
        #expect(cell(CGPoint(x: 85, y: 61), size) == [2, 4])
        #expect(cell(CGPoint(x: 999, y: 999), size) == [19, 7])
        #expect(cell(CGPoint(x: -5, y: -5), size) == [0, 0])
    }

    @Test func frameCoversItsCells() {
        let frame = WidgetGridLayout.frame(of: Area(column: 2, row: 1, width: 3, height: 2),
                                           in: CGSize(width: 640, height: 120))
        #expect(frame == CGRect(x: 64, y: 15, width: 96, height: 30))
    }

    @Test func outOfBoundsAreasCannotBePlaced() {
        #expect(WidgetGridLayout.canPlace(Area(column: 18, row: 6, width: 2, height: 2), avoiding: []))
        #expect(!WidgetGridLayout.canPlace(Area(column: 19, row: 0, width: 2, height: 1), avoiding: []))
        #expect(!WidgetGridLayout.canPlace(Area(column: 0, row: 7, width: 1, height: 2), avoiding: []))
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
        let kept = WidgetTile(componentID: big.id, column: 0, row: 0)
        let moved = WidgetTile(componentID: big.id, column: 4, row: 0)
        let orphan = WidgetTile(componentID: UUID(), column: 6, row: 2)
        let areas = WidgetGridLayout.areas(of: [kept, moved, orphan], components: WidgetComponents(habits: [big.id: big]), ignoring: moved.id)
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

struct TextComponentTests {
    private func text(width: Int = 3, height: Int = 1) -> TextSnapshot {
        TextSnapshot(id: UUID(), name: "Greeting", text: "Hello", width: width, height: height,
                     font: .serif, textSize: 20, colorHex: "", isBold: true, isItalic: false, alignment: .center)
    }

    @Test func componentsKnowTheSizeOfHabitsAndTexts() {
        let habit = HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 2, height: 2)
        let text = text(width: 4, height: 1)
        let components = WidgetComponents(habits: [habit.id: habit], texts: [text.id: text])
        #expect(components.size(of: habit.id).map { [$0.width, $0.height] } == [2, 2])
        #expect(components.size(of: text.id).map { [$0.width, $0.height] } == [4, 1])
        #expect(!components.contains(UUID()))

        let tiles = [WidgetTile(componentID: habit.id, column: 0, row: 0),
                     WidgetTile(componentID: text.id, column: 2, row: 3)]
        #expect(WidgetGridLayout.areas(of: tiles, components: components) == [
            .init(column: 0, row: 0, width: 2, height: 2),
            .init(column: 2, row: 3, width: 4, height: 1),
        ])
    }

    @Test func textSnapshotsRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("texts-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let texts = [text(), text(width: 8, height: 4)]
        try TextSnapshotStorage.save(texts, to: url)
        #expect(TextSnapshotStorage.load(from: url) == texts)
    }

    @Test func tilesSavedAsHabitIDStillDecode() throws {
        let id = UUID()
        let json = #"{"id":"\#(UUID().uuidString)","habitID":"\#(id.uuidString)","column":3,"row":1}"#
        let tile = try JSONDecoder().decode(WidgetTile.self, from: Data(json.utf8))
        #expect(tile.componentID == id && tile.column == 3 && tile.row == 1)
    }

    @MainActor @Test func duplicateTextKeepsStyleWithNewID() throws {
        let container = try ModelContainer(for: TextComponent.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let a = TextComponent(name: "A", text: "Hi", sortIndex: 0)
        a.font = .rounded
        a.isItalic = true
        a.alignment = .trailing
        a.size = EntryContainerSize(width: 5, height: 2)
        let b = TextComponent(name: "B", text: "Yo", sortIndex: 1)
        container.mainContext.insert(a)
        container.mainContext.insert(b)

        let copy = EntryOrdering.makeDuplicate(of: a, in: [a, b])
        #expect(copy.name == "A copy")
        #expect(copy.componentID != a.componentID)
        #expect(copy.sortIndex == 1 && b.sortIndex == 2)
        #expect(copy.snapshot.font == .rounded && copy.isItalic && copy.alignment == .trailing)
        #expect(copy.size == EntryContainerSize(width: 5, height: 2))
        #expect(copy.text == "Hi")
    }

    @MainActor @Test func snapshotClampsSize() {
        let t = TextComponent(name: "T", text: "x", sortIndex: 0)
        t.width = 25
        t.height = 0
        #expect(t.snapshot.width == WidgetGuides.columns && t.snapshot.height == 1)
    }
}

struct MisplacedTileTests {
    private func habit(_ width: Int, _ height: Int) -> HabitSnapshot {
        HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                      colorHex: "#34C759", width: width, height: height)
    }

    @Test func tilesThatFitAreFine() {
        let a = habit(2, 2), b = habit(2, 2)
        let tiles = [WidgetTile(componentID: a.id, column: 0, row: 0), WidgetTile(componentID: b.id, column: 2, row: 0)]
        let components = WidgetComponents(habits: [a.id: a, b.id: b])
        #expect(WidgetGridLayout.misplacedTiles(in: tiles, components: components).isEmpty)
    }

    @Test func grownTileSticksOut() {
        let wide = habit(4, 1), small = habit(1, 1)
        let sticksOut = WidgetTile(componentID: wide.id, column: 18, row: 0)  // columns 18…21
        let fine = WidgetTile(componentID: small.id, column: 0, row: 7)
        let overlapping = WidgetTile(componentID: wide.id, column: 0, row: 7) // covers `fine`
        let components = WidgetComponents(habits: [wide.id: wide, small.id: small])
        let misplaced = WidgetGridLayout.misplacedTiles(in: [sticksOut, fine, overlapping], components: components)
        // Overlapping is allowed: only the tile outside the grid is misplaced.
        #expect(misplaced == [sticksOut.id])
        #expect(WidgetGridLayout.misplacedTiles(in: [fine], components: components).isEmpty)
    }

    @Test func movedTileLiesOnTop() {
        let a = WidgetTile(componentID: UUID(), column: 0, row: 0)
        let b = WidgetTile(componentID: UUID(), column: 2, row: 0)
        let c = WidgetTile(componentID: UUID(), column: 4, row: 0)
        let moved = WidgetGridLayout.movingToTop(a.id, in: [a, b, c], column: 3, row: 1)
        #expect(moved.map(\.id) == [b.id, c.id, a.id])
        #expect(moved.last?.column == 3 && moved.last?.row == 1)
        #expect(WidgetGridLayout.movingToTop(UUID(), in: [a, b], column: 0, row: 0) == [a, b])
    }
}

/// The done checkmark always stays inside the tile.
struct CheckmarkPlacementTests {
    @Test func smallBadgeKeepsItsCorner() {
        let area = CGSize(width: 80, height: 60)
        let badge = CGSize(width: 30, height: 30)
        let check = HabitTileView.checkmarkPlacement(badge: badge, area: area)
        #expect(check.size == 10)
        // Badge spans x 25...55, y 15...45: checkmark near its top-right corner.
        #expect(abs(check.center.x - (55 - 3.2)) < 0.001)
        #expect(abs(check.center.y - (15 + 3.2)) < 0.001)
    }

    @Test func largeBadgeMovesCheckmarkInside() {
        let area = CGSize(width: 40, height: 32)
        let badge = CGSize(width: 48, height: 48) // shape at 150 %, cut off by the tile
        let check = HabitTileView.checkmarkPlacement(badge: badge, area: area)
        let half = check.size / 2
        #expect(check.center.x + half <= area.width)
        #expect(check.center.y - half >= 0)
        #expect(check.center.x - half >= 0 && check.center.y + half <= area.height)
    }
}
