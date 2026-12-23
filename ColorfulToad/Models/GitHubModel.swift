import Foundation
import Observation
import WidgetKit

/// The app's side of GitHub components: the cached statuses, checked again when the app opens,
/// when a GitHub component changes, and when its status pill is tapped.
@MainActor
@Observable
final class GitHubModel {
    private(set) var statuses: [String: GitHubStatus]
    private var isUpdating = false

    init() {
        statuses = GitHubStatusStorage.load()
    }

    func status(for username: String) -> GitHubStatus? {
        statuses[GitHubContributions.normalized(username)]
    }

    func refresh(_ usernames: [String], force: Bool = false) async {
        guard !usernames.isEmpty, !isUpdating else { return }
        isUpdating = true
        defer { isUpdating = false }
        // Pick up checks the widget made in the meantime.
        let stored = GitHubStatusStorage.load()
        let updated = await GitHubUpdater.update(usernames, in: stored.merging(statuses) { saved, _ in saved }, force: force)
        if updated != statuses {
            statuses = updated
            try? GitHubStatusStorage.save(updated)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
