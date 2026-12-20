import Foundation
import Testing
@testable import ColorfulToad

/// The dragged habit or tile travels with the drag as a text payload; drop targets read it back.
struct DragItemTests {
    typealias DragItem = WidgetDragItem

    @Test func payloadRoundTripsForHabitsAndTiles() {
        let id = UUID()
        #expect(DragItem(payload: DragItem.habit(id).payload) == .habit(id))
        #expect(DragItem(payload: DragItem.tile(id).payload) == .tile(id))
    }

    @Test func habitAndTileWithTheSameIDStayApart() {
        let id = UUID()
        #expect(DragItem.habit(id).payload != DragItem.tile(id).payload)
    }

    @Test func unknownPayloadsAreIgnored() {
        #expect(DragItem(payload: nil) == nil)
        #expect(DragItem(payload: "") == nil)
        #expect(DragItem(payload: "hello") == nil)
        #expect(DragItem(payload: "habit:not-a-uuid") == nil)
        #expect(DragItem(payload: "toggle:\(UUID().uuidString)") == nil)
    }
}
