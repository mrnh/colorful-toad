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

    var shape: EntryShape { EntryShape(rawValue: shapeName) ?? .circle }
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

private struct HabitSnapshotsKey: EnvironmentKey {
    static let defaultValue: [UUID: HabitSnapshot] = [:]
}

extension EnvironmentValues {
    /// The habits that widget tiles can show, by id.
    var habitSnapshots: [UUID: HabitSnapshot] {
        get { self[HabitSnapshotsKey.self] }
        set { self[HabitSnapshotsKey.self] = newValue }
    }
}
