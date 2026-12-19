import Foundation
import SwiftUI

/// Pure helpers for the list's order and input, kept out of the views so they can be unit tested.
enum EntryOrdering {
    /// Sort index for an entry appended at the bottom of the list.
    static func nextSortIndex(after entries: [ListEntry]) -> Int {
        (entries.map(\.sortIndex).max() ?? -1) + 1
    }

    /// Applies a drag-and-drop move and renumbers `sortIndex` as 0, 1, 2, … in the new order.
    /// `entries` must be in their current display order.
    static func move(_ entries: [ListEntry], fromOffsets source: IndexSet, toOffset destination: Int) {
        var reordered = entries
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, entry) in reordered.enumerated() where entry.sortIndex != index {
            entry.sortIndex = index
        }
    }

    /// The title to save, or `nil` if the input is empty after trimming whitespace.
    static func normalizedTitle(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
