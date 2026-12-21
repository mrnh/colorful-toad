import Foundation

/// A home screen widget the user designed in "Manage widgets".
/// Shared by the app and the widget extension (both targets compile `Shared/`).
struct WidgetDesign: Codable, Identifiable, Hashable, Sendable {
    static let maxToggles = 5
    static let textSizeRange: ClosedRange<Double> = 12...28

    var id: UUID
    /// Shown in the list and when picking the design via "Edit Widget" on the home screen.
    var name: String
    /// One line at the top of the widget. May be empty; truncated if too long.
    var text: String
    var font: WidgetFontStyle
    var textSize: Double
    var toggles: [WidgetToggle]
    /// Components placed on the 16 × 8 grid.
    var tiles: [WidgetTile]
    /// "#RRGGBB", or empty for the system background (white, or black in dark mode).
    var backgroundHex: String
    var margin: WidgetMargin
    /// See `WidgetGuides.gridVersion`.
    var gridVersion = WidgetGuides.gridVersion

    init(
        id: UUID = UUID(),
        name: String,
        text: String,
        font: WidgetFontStyle = .standard,
        textSize: Double = 20,
        toggles: [WidgetToggle] = [],
        tiles: [WidgetTile] = [],
        backgroundHex: String = "",
        margin: WidgetMargin = .standard
    ) {
        self.id = id
        self.name = name
        self.text = text
        self.font = font
        self.textSize = textSize
        self.toggles = toggles
        self.tiles = tiles
        self.backgroundHex = backgroundHex
        self.margin = margin
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, text, font, textSize, toggles, tiles, backgroundHex, margin, gridVersion
    }

    /// Tolerates designs saved before tiles existed (and any missing older field).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        font = try c.decodeIfPresent(WidgetFontStyle.self, forKey: .font) ?? .standard
        textSize = try c.decodeIfPresent(Double.self, forKey: .textSize) ?? 20
        toggles = try c.decodeIfPresent([WidgetToggle].self, forKey: .toggles) ?? []
        tiles = try c.decodeIfPresent([WidgetTile].self, forKey: .tiles) ?? []
        backgroundHex = try c.decodeIfPresent(String.self, forKey: .backgroundHex) ?? ""
        margin = (try? c.decodeIfPresent(WidgetMargin.self, forKey: .margin)) ?? .standard
        // Designs from the 8 × 4 grid: move every tile to the same place on the 16 × 8 grid.
        if GridMigration.needsMigration(try c.decodeIfPresent(Int.self, forKey: .gridVersion)) {
            tiles = tiles.map(GridMigration.tile)
        }
        gridVersion = WidgetGuides.gridVersion
    }

    /// A new design starts empty.
    static func sample(name: String) -> WidgetDesign {
        WidgetDesign(name: name, text: "")
    }

    /// The previous starting point with text and a toggle, kept for the hidden text/toggle editor.
    static func textAndToggleSample(name: String) -> WidgetDesign {
        WidgetDesign(name: name, text: "My widget", toggles: [WidgetToggle(name: "Toggle", color: .green)])
    }

    var canAddToggle: Bool { toggles.count < Self.maxToggles }

    /// Adds a toggle unless the design already has the maximum.
    mutating func addToggle() {
        guard canAddToggle else { return }
        let color = WidgetColor.allCases[toggles.count % WidgetColor.allCases.count]
        toggles.append(WidgetToggle(name: "Toggle \(toggles.count + 1)", color: color))
    }

    /// Text size limited to `textSizeRange`, so the text can't push the toggles out of the widget.
    var clampedTextSize: Double {
        min(max(textSize, Self.textSizeRange.lowerBound), Self.textSizeRange.upperBound)
    }

    /// A copy with a new id and a "copy" name.
    func duplicated(existingNames: [String]) -> WidgetDesign {
        var copy = self
        copy.id = UUID()
        copy.toggles = toggles.map { var t = $0; t.id = UUID(); return t }
        copy.tiles = tiles.map { var t = $0; t.id = UUID(); return t }
        copy.name = WidgetDesign.uniqueName(base: "\(name) copy", existing: existingNames)
        return copy
    }

    /// `base`, or `base 2`, `base 3`, … whichever is not taken yet.
    static func uniqueName(base: String, existing: [String]) -> String {
        guard existing.contains(base) else { return base }
        var number = 2
        while existing.contains("\(base) \(number)") { number += 1 }
        return "\(base) \(number)"
    }
}

/// A component (habit or text) placed on a widget. Its size comes from the component,
/// so it follows later changes.
struct WidgetTile: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    /// A habit's `habitID` or a text's `componentID`.
    var componentID: UUID
    /// Top-left cell, 0…15.
    var column: Int
    /// Top-left cell, 0…15.
    var row: Int

    init(id: UUID = UUID(), componentID: UUID, column: Int, row: Int) {
        self.id = id
        self.componentID = componentID
        self.column = column
        self.row = row
    }

    /// Stored as "habitID" since 0.12.0, when tiles could only be habits.
    private enum CodingKeys: String, CodingKey {
        case id, componentID = "habitID", column, row
    }
}

struct WidgetToggle: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    var color: WidgetColor
    var isOn: Bool

    init(id: UUID = UUID(), name: String, color: WidgetColor, isOn: Bool = false) {
        self.id = id
        self.name = name
        self.color = color
        self.isOn = isOn
    }
}

/// Space between the widget's edge and the 16 × 8 grid.
enum WidgetMargin: String, Codable, CaseIterable, Identifiable, Sendable {
    /// The system's usual widget margins (16 pt on most iPhones).
    case standard
    /// The grid reaches the widget's edges, so everything on it gets larger.
    case none

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standard: "Default"
        case .none: "None"
        }
    }

    /// Margin used in the app's previews.
    var previewPadding: CGFloat { self == .standard ? 16 : 0 }
}

/// The five text styles offered in the editor.
enum WidgetFontStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case standard, rounded, serif, monospaced, bold

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standard: "Default"
        case .rounded: "Rounded"
        case .serif: "Serif"
        case .monospaced: "Monospaced"
        case .bold: "Bold"
        }
    }
}

enum WidgetColor: String, Codable, CaseIterable, Identifiable, Sendable {
    case green, blue, orange, pink, purple, red, yellow, teal, indigo, mint

    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }
}
