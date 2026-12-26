import Foundation
import SwiftUI

/// What a widget needs to know about a habit. The app writes these to the App Group
/// whenever habits change; the widget extension reads them. Tiles refer to habits by `id`,
/// so changes to a habit show up in every widget, and deleted habits disappear from them.
struct HabitSnapshot: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var title: String
    var iconName: String
    var shapeName: String
    var colorHex: String
    var width: Int
    var height: Int
    /// When the habit is due; its status resets to open at `resetMinutes` on those days.
    var recurrence: Recurrence
    /// Minutes after midnight, 0 = 00:00.
    var resetMinutes: Int
    /// "#RRGGBB" of the icon (the shape uses `colorHex`).
    var iconColorHex: String
    /// Shape side as a share of the container's shorter side (0.3…1.5; above 1 it is cut off).
    var shapeScale: Double
    /// Icon size relative to its default size in the shape (0.5…2.5).
    var iconScale: Double
    /// Optional text above, below or on top of the shape.
    var label: HabitLabel?
    /// Width and height of a stretched circle or rectangle in grid cells (half-cell steps);
    /// 0 means the usual square shape sized by `shapeScale`.
    var shapeWidth: Double
    var shapeHeight: Double
    /// See `WidgetGuides.gridVersion`.
    var gridVersion = WidgetGuides.gridVersion
    /// Set for a GitHub component: the status comes from this user's contribution calendar
    /// (done when there is a contribution today), not from taps. `nil` for normal habits.
    var githubUsername: String?

    var isGitHub: Bool { githubUsername.map { !$0.isEmpty } ?? false }
    /// Set for a Duolingo component: done when this user's streak was extended today.
    var duolingoUsername: String?

    var isDuolingo: Bool { duolingoUsername.map { !$0.isEmpty } ?? false }
    /// GitHub or Duolingo: the status comes from the internet, not from taps.
    var isOnline: Bool { isGitHub || isDuolingo }
    /// Rounded corners in points at widget size (not for circles).
    var cornerRadius: Double
    /// A thin border around the tile (off by default).
    var showsBorder = false

    static let defaultCornerRadius = 10.0
    static let cornerRadiusRange: ClosedRange<Double> = 0...50

    var isShapeStretched: Bool { shape.isStretchable && shapeWidth > 0 && shapeHeight > 0 }

    static let defaultIconColorHex = "#FFFFFF"
    static let defaultShapeScale = 0.8
    static let shapeScaleRange: ClosedRange<Double> = 0.3...1.5
    static let iconScaleRange: ClosedRange<Double> = 0.5...2.5

    var shape: EntryShape { EntryShape(rawValue: shapeName) ?? .circle }

    init(
        id: UUID, title: String, iconName: String, shapeName: String, colorHex: String,
        width: Int, height: Int, recurrence: Recurrence = .default, resetMinutes: Int = 0,
        iconColorHex: String = HabitSnapshot.defaultIconColorHex, shapeScale: Double = HabitSnapshot.defaultShapeScale,
        iconScale: Double = 1, label: HabitLabel? = nil, shapeWidth: Double = 0, shapeHeight: Double = 0,
        cornerRadius: Double = HabitSnapshot.defaultCornerRadius, githubUsername: String? = nil,
        duolingoUsername: String? = nil, showsBorder: Bool = false
    ) {
        self.id = id
        self.title = title
        self.iconName = iconName
        self.shapeName = shapeName
        self.colorHex = colorHex
        self.width = width
        self.height = height
        self.recurrence = recurrence
        self.resetMinutes = resetMinutes
        self.iconColorHex = iconColorHex
        self.shapeScale = shapeScale
        self.iconScale = iconScale
        self.label = label
        self.shapeWidth = shapeWidth
        self.shapeHeight = shapeHeight
        self.cornerRadius = cornerRadius
        self.githubUsername = githubUsername
        self.duolingoUsername = duolingoUsername
        self.showsBorder = showsBorder
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, iconName, shapeName, colorHex, width, height, recurrence, resetMinutes
        case iconColorHex, shapeScale, iconScale, label, shapeWidth, shapeHeight, cornerRadius, gridVersion, githubUsername, duolingoUsername, showsBorder
    }

    /// Tolerates files written before habits had a status (0.12/0.13).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        iconName = try c.decode(String.self, forKey: .iconName)
        shapeName = try c.decode(String.self, forKey: .shapeName)
        colorHex = try c.decode(String.self, forKey: .colorHex)
        width = try c.decode(Int.self, forKey: .width)
        height = try c.decode(Int.self, forKey: .height)
        recurrence = (try? c.decodeIfPresent(Recurrence.self, forKey: .recurrence)) ?? .default
        resetMinutes = try c.decodeIfPresent(Int.self, forKey: .resetMinutes) ?? 0
        iconColorHex = try c.decodeIfPresent(String.self, forKey: .iconColorHex) ?? Self.defaultIconColorHex
        shapeScale = try c.decodeIfPresent(Double.self, forKey: .shapeScale) ?? Self.defaultShapeScale
        iconScale = try c.decodeIfPresent(Double.self, forKey: .iconScale) ?? 1
        label = try? c.decodeIfPresent(HabitLabel.self, forKey: .label)
        shapeWidth = try c.decodeIfPresent(Double.self, forKey: .shapeWidth) ?? 0
        shapeHeight = try c.decodeIfPresent(Double.self, forKey: .shapeHeight) ?? 0
        cornerRadius = try c.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? Self.defaultCornerRadius
        githubUsername = try? c.decodeIfPresent(String.self, forKey: .githubUsername)
        duolingoUsername = try? c.decodeIfPresent(String.self, forKey: .duolingoUsername)
        showsBorder = (try? c.decodeIfPresent(Bool.self, forKey: .showsBorder)) ?? false
        // Written for the 8 × 4 grid: twice the cells on the 16 × 8 grid.
        if GridMigration.needsMigration(try c.decodeIfPresent(Int.self, forKey: .gridVersion)) {
            width = GridMigration.size(width)
            height = GridMigration.size(height)
            shapeWidth = GridMigration.shapeUnits(shapeWidth)
            shapeHeight = GridMigration.shapeUnits(shapeHeight)
        }
        gridVersion = WidgetGuides.gridVersion
    }
}

enum HabitSnapshotStorage {
    static let fileName = "habits.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [HabitSnapshot] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([HabitSnapshot].self, from: data)) ?? []
    }

    static func save(_ habits: [HabitSnapshot], to url: URL = defaultURL) throws {
        try JSONEncoder().encode(habits).write(to: url, options: .atomic)
    }
}

extension [HabitSnapshot] {
    var byID: [UUID: HabitSnapshot] {
        Dictionary(map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }
}

/// Sizes of stretched circles and rectangles. They are measured in half steps of a square unit,
/// the shorter side of a grid cell, so that 1.5 × 1.5 is a true circle or square.
enum ShapeSizing {
    static func unit(cell: CGSize) -> CGFloat { min(cell.width, cell.height) }

    /// The size the shape has before it is stretched (the shape size percentage of the
    /// container's shorter side), rounded to half units, so "Back to circle" matches the steppers.
    static func automaticUnits(shape: EntryShape, shapeScale: Double, container: CGSize, cell: CGSize) -> Double {
        let side = Double(min(container.width, container.height)) * shapeScale
        // The square used to sit inside a circle of `side`; keep that size.
        let edge = shape == .square ? side / 2.squareRoot() : side
        return halfSteps(edge / Double(unit(cell: cell)))
    }

    /// The largest value that still fits `points`, in half units.
    static func maximumUnits(points: CGFloat, cell: CGSize) -> Double {
        max(0.5, (Double(points / unit(cell: cell)) * 2).rounded(.down) / 2)
    }

    static func halfSteps(_ units: Double) -> Double {
        max(0.5, (units * 2).rounded() / 2)
    }

    /// Width and height in units: the stretched values, or the automatic square/circle.
    static func units(for habit: HabitSnapshot, container: CGSize, cell: CGSize) -> (width: Double, height: Double) {
        if habit.isShapeStretched { return (habit.shapeWidth, habit.shapeHeight) }
        let side = automaticUnits(shape: habit.shape, shapeScale: habit.shapeScale, container: container, cell: cell)
        return (side, side)
    }
}
