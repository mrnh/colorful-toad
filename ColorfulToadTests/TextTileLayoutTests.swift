import SwiftUI
import Testing
import UIKit
@testable import ColorfulToad

/// A text tile never grows beyond the room it is given (0.32.2): text that doesn't fit is cut
/// off at the tile, instead of spilling over neighboring tiles or the editor's form.
@MainActor
struct TextTileLayoutTests {
    private func snapshot(_ text: String) -> TextSnapshot {
        TextSnapshot(id: UUID(), name: "T", text: text, width: 4, height: 1, font: .standard, textSize: 17,
                     colorHex: "", isBold: false, isItalic: false, alignment: .leading)
    }

    @Test func tileStaysInsideItsFrame() {
        let room = CGSize(width: 120, height: 6) // less than one line of 17 pt text
        let size = UIHostingController(rootView: TextTileView(text: snapshot("Hello"), showsOutline: true))
            .sizeThatFits(in: room)
        #expect(size.height <= room.height + 0.5, "\(size)")
        #expect(size.width <= room.width + 0.5, "\(size)")
    }

    @Test func tileStillFillsLargerRoom() {
        let room = CGSize(width: 200, height: 80)
        let size = UIHostingController(rootView: TextTileView(text: snapshot("Hello")))
            .sizeThatFits(in: room)
        #expect(abs(size.height - room.height) < 0.5 && abs(size.width - room.width) < 0.5, "\(size)")
    }
}
