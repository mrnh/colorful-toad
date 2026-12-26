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
    /// "#RRGGBB" of the icon; `colorHex` is the shape's color.
    var iconColorHex: String = HabitSnapshot.defaultIconColorHex
    /// See `HabitSnapshot.shapeScale` and `iconScale`.
    var shapeScale: Double = HabitSnapshot.defaultShapeScale
    var iconScale: Double = 1
    /// Stretched circle/rectangle size in grid cells; 0 = square (see `HabitSnapshot.shapeWidth`).
    var shapeWidth: Double = 0
    var shapeHeight: Double = 0
    /// Set for a GitHub component (see `HabitSnapshot.githubUsername`); empty for normal habits.
    var githubUsername: String = ""
    /// Set for a Duolingo component (see `HabitSnapshot.duolingoUsername`); empty otherwise.
    var duolingoUsername: String = ""
    /// Rounded corners in points at widget size (not for circles).
    var cornerRadius: Double = HabitSnapshot.defaultCornerRadius
    /// Top/bottom text lies over the shape instead of shrinking it.
    var textCoversIcon: Bool = false
    /// A thin border around the tile (see `HabitSnapshot.showsBorder`).
    var showsBorder: Bool = false
    /// Whether the optional text is shown, where, and how it looks (JSON-encoded `TextStyle`).
    var showsText: Bool = false
    var textPositionName: String = HabitTextPosition.bottom.rawValue
    var textStyleData: Data?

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

    var textPosition: HabitTextPosition {
        get { HabitTextPosition(rawValue: textPositionName) ?? .bottom }
        set { textPositionName = newValue.rawValue }
    }

    /// The text's content and look; "Text" until the user changes it.
    var textStyle: TextStyle {
        get {
            guard let textStyleData else { return .habitDefault }
            return (try? JSONDecoder().decode(TextStyle.self, from: textStyleData)) ?? .habitDefault
        }
        set {
            textStyleData = try? JSONEncoder().encode(newValue)
        }
    }

    var isGitHub: Bool { !githubUsername.isEmpty }
    var isDuolingo: Bool { !duolingoUsername.isEmpty }
    /// GitHub or Duolingo: the status comes from the internet, not from taps.
    var onlineService: OnlineService? { isGitHub ? .github : (isDuolingo ? .duolingo : nil) }
    var isOnline: Bool { onlineService != nil }

    var label: HabitLabel? {
        showsText ? HabitLabel(position: textPosition, style: textStyle, coversIcon: textCoversIcon) : nil
    }

    /// Copies the look (colors, sizes, text), not the name, schedule or position in the list.
    func copyLook(from other: ListEntry) {
        iconColorHex = other.iconColorHex
        shapeScale = other.shapeScale
        iconScale = other.iconScale
        shapeWidth = other.shapeWidth
        shapeHeight = other.shapeHeight
        cornerRadius = other.cornerRadius
        textCoversIcon = other.textCoversIcon
        showsText = other.showsText
        textPositionName = other.textPositionName
        textStyleData = other.textStyleData
        showsBorder = other.showsBorder
    }

    /// What widgets need to draw this habit.
    var snapshot: HabitSnapshot {
        HabitSnapshot(
            id: habitID, title: title, iconName: iconName, shapeName: shapeName,
            colorHex: colorHex, width: containerSize.width, height: containerSize.height,
            // GitHub and Duolingo components reset daily at midnight, whatever was stored.
            recurrence: isOnline ? .daily : recurrence, resetMinutes: isOnline ? 0 : resetMinutes,
            iconColorHex: iconColorHex, shapeScale: shapeScale, iconScale: iconScale, label: label,
            shapeWidth: shapeWidth, shapeHeight: shapeHeight, cornerRadius: cornerRadius,
            githubUsername: isGitHub ? githubUsername : nil,
            duolingoUsername: isDuolingo ? duolingoUsername : nil,
            showsBorder: showsBorder
        )
    }
}
