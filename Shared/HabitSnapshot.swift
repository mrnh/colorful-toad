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

    var shape: EntryShape { EntryShape(rawValue: shapeName) ?? .circle }

    init(
        id: UUID, title: String, iconName: String, shapeName: String, colorHex: String,
        width: Int, height: Int, recurrence: Recurrence = .default, resetMinutes: Int = 0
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
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, iconName, shapeName, colorHex, width, height, recurrence, resetMinutes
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
