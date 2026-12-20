import Foundation
import SwiftData

/// One entry in the main list. Stored locally with SwiftData.
/// New properties have defaults so entries saved by older versions migrate automatically.
@Model
final class ListEntry {
    var title: String
    /// Stable id that widgets use to refer to this habit. Entries saved before this
    /// existed may share one value after migration; `EntryOrdering.ensureUniqueHabitIDs` fixes that.
    var habitID: UUID = UUID()
    /// Position in the list, 0 at the top. Rewritten when the user reorders.
    var sortIndex: Int
    var createdAt: Date
    /// SF Symbol name, one of `EntryIcons.all`.
    var iconName: String = EntryIcons.default
    /// Raw value of `EntryShape`.
    var shapeName: String = EntryShape.circle.rawValue
    /// "#RRGGBB".
    var colorHex: String = HexColor.default
    /// Icon container size in widget grid cells (see `EntryContainerSize`).
    var containerWidth: Int = 1
    var containerHeight: Int = 1
    /// JSON-encoded `Recurrence`; `nil` means the default (daily).
    var recurrenceData: Data?
    /// The time the status resets to open on due days, in minutes after midnight (0 = 00:00).
    var resetMinutes: Int = 0

    init(
        title: String,
        sortIndex: Int,
        iconName: String = EntryIcons.default,
        shape: EntryShape = .circle,
        colorHex: String = HexColor.default,
        recurrence: Recurrence = .default,
        createdAt: Date = .now
    ) {
        self.title = title
        self.habitID = UUID()
        self.sortIndex = sortIndex
        self.iconName = iconName
        self.shapeName = shape.rawValue
        self.colorHex = colorHex
        self.createdAt = createdAt
        self.recurrence = recurrence
    }

    var containerSize: EntryContainerSize {
        get { EntryContainerSize(width: containerWidth, height: containerHeight) }
        set {
            containerWidth = newValue.width
            containerHeight = newValue.height
        }
    }

    var shape: EntryShape {
        get { EntryShape(rawValue: shapeName) ?? .circle }
        set { shapeName = newValue.rawValue }
    }

    /// When the entry is due. Stored as JSON so new options can be added later.
    var recurrence: Recurrence {
        get {
            guard let recurrenceData else { return .default }
            return (try? JSONDecoder().decode(Recurrence.self, from: recurrenceData)) ?? .default
        }
        set {
            recurrenceData = try? JSONEncoder().encode(newValue)
        }
    }

    /// What widgets need to draw this habit.
    var snapshot: HabitSnapshot {
        HabitSnapshot(
            id: habitID, title: title, iconName: iconName, shapeName: shapeName,
            colorHex: colorHex, width: containerSize.width, height: containerSize.height,
            recurrence: recurrence, resetMinutes: resetMinutes
        )
    }
}
