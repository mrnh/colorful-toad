import Foundation
import SwiftData

/// One-time adjustment for 0.29.1, where own pictures became `CustomIcons.pictureBoost` times
/// bigger at 100 %. Pictures the user had scaled up keep their look (250 % → about 148 %);
/// pictures at 100 % or less simply get the new, bigger default.
enum CustomIconSizeMigration {
    static let key = "customIconSizeVersion"
    static let version = 1

    static func adjusted(_ iconScale: Double) -> Double {
        guard iconScale > 1 else { return iconScale }
        return max(1, iconScale / CustomIcons.pictureBoost)
    }

    static func migrateIfNeeded(context: ModelContext, defaults: UserDefaults = .standard) {
        guard (defaults.object(forKey: key) as? Int ?? 0) < version else { return }
        let entries = (try? context.fetch(FetchDescriptor<ListEntry>())) ?? []
        for entry in entries where CustomIcons.isCustom(entry.iconName) {
            entry.iconScale = adjusted(entry.iconScale)
        }
        do {
            try context.save()
            defaults.set(version, forKey: key)
        } catch {
            // Not marked as done: tried again at the next launch.
        }
    }
}
