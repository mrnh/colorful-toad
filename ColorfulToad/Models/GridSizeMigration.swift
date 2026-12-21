import Foundation
import SwiftData

/// One-time conversion of the saved habits and texts from the 8 × 4 grid to the 16 × 8 grid
/// (0.23.0): every size doubles, so components look the same. Widget designs and the files the
/// widget reads convert themselves when they are loaded (see `GridMigration`).
enum GridSizeMigration {
    static let key = "componentGridVersion"

    static func migrateIfNeeded(context: ModelContext, defaults: UserDefaults = .standard) {
        let version = defaults.object(forKey: key) as? Int
        guard GridMigration.needsMigration(version) else { return }
        let entries = (try? context.fetch(FetchDescriptor<ListEntry>())) ?? []
        let texts = (try? context.fetch(FetchDescriptor<TextComponent>())) ?? []
        for entry in entries {
            entry.containerWidth = GridMigration.size(entry.containerWidth)
            entry.containerHeight = GridMigration.size(entry.containerHeight)
            entry.shapeWidth = GridMigration.shapeUnits(entry.shapeWidth)
            entry.shapeHeight = GridMigration.shapeUnits(entry.shapeHeight)
        }
        for text in texts {
            text.width = GridMigration.size(text.width)
            text.height = GridMigration.size(text.height)
        }
        do {
            try context.save()
            defaults.set(WidgetGuides.gridVersion, forKey: key)
        } catch {
            // Not marked as done: tried again at the next launch.
        }
    }
}
