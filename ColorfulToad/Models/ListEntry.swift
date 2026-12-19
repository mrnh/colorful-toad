import Foundation
import SwiftData

/// One entry in the main list. Stored locally with SwiftData.
@Model
final class ListEntry {
    var title: String
    /// Position in the list, 0 at the top. Rewritten when the user reorders.
    var sortIndex: Int
    var createdAt: Date

    init(title: String, sortIndex: Int, createdAt: Date = .now) {
        self.title = title
        self.sortIndex = sortIndex
        self.createdAt = createdAt
    }
}
