import Foundation

/// Reads and writes the designs as one JSON file in the App Group container,
/// so the app and the widget extension see the same data.
enum WidgetDesignStorage {
    static let appGroupID = "group.com.mrnh.ColorfulToad"
    static let fileName = "widget-designs.json"

    /// Falls back to the app's own Documents folder if the App Group is unavailable
    /// (the widget then can't see the designs, but the app keeps working).
    static var defaultURL: URL {
        let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return container.appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [WidgetDesign] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([WidgetDesign].self, from: data)) ?? []
    }

    static func save(_ designs: [WidgetDesign], to url: URL = defaultURL) throws {
        let data = try JSONEncoder().encode(designs)
        try data.write(to: url, options: .atomic)
    }

    /// Flips one toggle and saves. Used by the home screen widget's buttons.
    /// Returns `false` if the design or toggle no longer exists.
    @discardableResult
    static func flipToggle(designID: UUID, toggleID: UUID, at url: URL = defaultURL) throws -> Bool {
        var designs = load(from: url)
        guard let d = designs.firstIndex(where: { $0.id == designID }),
              let t = designs[d].toggles.firstIndex(where: { $0.id == toggleID })
        else { return false }
        designs[d].toggles[t].isOn.toggle()
        try save(designs, to: url)
        return true
    }
}
