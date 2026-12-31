import Foundation
import Testing
@testable import ColorfulToad

/// Top / center / bottom for text components (0.40.0).
struct VerticalAlignmentTests {
    private func snapshot(_ alignment: TextVerticalAlignment = .center) -> TextSnapshot {
        TextSnapshot(
            id: UUID(), name: "T", text: "Hi", width: 4, height: 2, font: .standard, textSize: 12,
            colorHex: "", isBold: false, isItalic: false, alignment: .leading, verticalAlignment: alignment
        )
    }

    @Test func roundTripsAndDefaultsToCenter() throws {
        let bottom = try JSONDecoder().decode(TextSnapshot.self, from: JSONEncoder().encode(snapshot(.bottom)))
        #expect(bottom.verticalAlignment == .bottom)
        // Saved before 0.40.0: no key, centered as before.
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(snapshot(.top))) as! [String: Any]
        json.removeValue(forKey: "verticalAlignment")
        let old = try JSONDecoder().decode(TextSnapshot.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.verticalAlignment == .center)
    }
}
