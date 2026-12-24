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

    /// A copy of `entry` placed right below it: entries after it move down by one.
    /// The copy is not inserted into a model context; the caller does that.
    /// `entries` must be in their current display order.
    static func makeDuplicate(of entry: ListEntry, in entries: [ListEntry]) -> ListEntry {
        for other in entries where other.sortIndex > entry.sortIndex {
            other.sortIndex += 1
        }
        let copy = ListEntry(
            title: WidgetDesign.uniqueName(base: "\(entry.title) copy", existing: entries.map(\.title)),
            sortIndex: entry.sortIndex + 1,
            iconName: entry.iconName,
            shape: entry.shape,
            colorHex: entry.colorHex,
            recurrence: entry.recurrence
        )
        copy.containerSize = entry.containerSize
        copy.githubUsername = entry.githubUsername
        copy.duolingoUsername = entry.duolingoUsername
        copy.resetMinutes = entry.resetMinutes
        copy.copyLook(from: entry)
        return copy
    }

    /// Gives every entry its own `habitID` (keeps the first of any duplicates).
    /// Returns `true` if anything changed.
    @discardableResult
    static func ensureUniqueHabitIDs(_ entries: [ListEntry]) -> Bool {
        var seen = Set<UUID>()
        var changed = false
        for entry in entries {
            if seen.contains(entry.habitID) {
                entry.habitID = UUID()
                changed = true
            }
            seen.insert(entry.habitID)
        }
        return changed
    }

    /// The title to save, or `nil` if the input is empty after trimming whitespace.
    static func normalizedTitle(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    // MARK: - Text components

    static func nextSortIndex(after texts: [TextComponent]) -> Int {
        (texts.map(\.sortIndex).max() ?? -1) + 1
    }

    /// Same as the habit version, for the Text list.
    static func move(_ texts: [TextComponent], fromOffsets source: IndexSet, toOffset destination: Int) {
        var reordered = texts
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, text) in reordered.enumerated() where text.sortIndex != index {
            text.sortIndex = index
        }
    }

    /// A copy of `text` placed right below it, with its own id. Not inserted; the caller does that.
    static func makeDuplicate(of text: TextComponent, in texts: [TextComponent]) -> TextComponent {
        for other in texts where other.sortIndex > text.sortIndex {
            other.sortIndex += 1
        }
        let copy = TextComponent(
            name: WidgetDesign.uniqueName(base: "\(text.name) copy", existing: texts.map(\.name)),
            text: text.text,
            sortIndex: text.sortIndex + 1
        )
        copy.copyStyle(from: text)
        return copy
    }
}
