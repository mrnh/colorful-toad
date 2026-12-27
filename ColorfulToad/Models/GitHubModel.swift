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
    private var queue = RefreshQueue<String>()

    init() {
        statuses = GitHubStatusStorage.load()
    }

    func status(for username: String) -> GitHubStatus? {
        statuses[GitHubContributions.normalized(username)]
    }

    /// Checks what's due. Requests made while a check is running are done right after it.
    func refresh(_ usernames: [String], force: Bool = false) async {
        queue.add(usernames, force: force)
        guard !isUpdating else { return }
        isUpdating = true
        // Its own task: SwiftUI cancels the calling one when the list of components changes,
        // which would end the check as "not reachable".
        await Task { await runQueue() }.value
    }

    private func runQueue() async {
        defer { isUpdating = false }
        var tried: [String] = []
        while let next = queue.next(tried: tried) {
            tried += next.items
            // Pick up checks the widget made in the meantime.
            let stored = GitHubStatusStorage.load()
            let updated = await GitHubUpdater.update(next.items, in: stored.merging(statuses) { saved, _ in saved }, force: next.force)
            if updated != statuses {
                statuses = updated
                try? GitHubStatusStorage.save(updated)
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }
}
