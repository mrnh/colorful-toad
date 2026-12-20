import Foundation
import SwiftData

/// One entry in the main list. Stored locally with SwiftData.
/// New properties have defaults so entries saved by older versions migrate automatically.
@Model
final class ListEntry {
    var title: String
    /// Position in the list, 0 at the top. Rewritten when the user reorders.
    var sortIndex: Int
    var createdAt: Date
    /// SF Symbol name, one of `EntryIcons.all`.
    var iconName: String = EntryIcons.default
    /// Raw value of `EntryShape`.
    var shapeName: String = EntryShape.circle.rawValue
    /// "#RRGGBB".
    var colorHex: String = HexColor.default

    init(
        title: String,
        sortIndex: Int,
        iconName: String = EntryIcons.default,
        shape: EntryShape = .circle,
        colorHex: String = HexColor.default,
        createdAt: Date = .now
    ) {
        self.title = title
        self.sortIndex = sortIndex
        self.iconName = iconName
        self.shapeName = shape.rawValue
        self.colorHex = colorHex
        self.createdAt = createdAt
    }

    var shape: EntryShape {
        get { EntryShape(rawValue: shapeName) ?? .circle }
        set { shapeName = newValue.rawValue }
    }
}
