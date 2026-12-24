import Foundation
import Observation
import WidgetKit

/// The app's side of Duolingo components, like `GitHubModel`: the cached streaks, checked again
/// when the app opens, when a Duolingo component changes, and when its status pill is tapped.
@MainActor
@Observable
final class DuolingoModel {
    private(set) var statuses: [String: DuolingoStatus]
    private var isUpdating = false

    init() {
        statuses = DuolingoStatusStorage.load()
    }

    func status(for username: String) -> DuolingoStatus? {
        statuses[DuolingoStreak.key(username)]
    }

    func refresh(_ usernames: [String], force: Bool = false) async {
        guard !usernames.isEmpty, !isUpdating else { return }
        isUpdating = true
        defer { isUpdating = false }
        // Pick up checks the widget made in the meantime.
        let stored = DuolingoStatusStorage.load()
        let updated = await DuolingoUpdater.update(usernames, in: stored.merging(statuses) { saved, _ in saved }, force: force)
        if updated != statuses {
            statuses = updated
            try? DuolingoStatusStorage.save(updated)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
