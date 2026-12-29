import Foundation
import Observation
import WidgetKit

/// The app's side of news components: the cached headlines, checked again when the app opens
/// and when a news component is added (at most every 15 minutes, shared with the widget).
@MainActor
@Observable
final class NewsModel {
    private(set) var status: NewsStatus
    private var isUpdating = false

    init() {
        status = NewsStorage.load()
    }

    func refresh(force: Bool = false) async {
        guard !isUpdating else { return }
        isUpdating = true
        defer { isUpdating = false }
        // Pick up a check the widget made in the meantime. Its own task, so SwiftUI
        // cancelling the caller doesn't end the request.
        let stored = NewsStorage.load()
        let current = (stored.checkedAt ?? .distantPast) > (status.checkedAt ?? .distantPast) ? stored : status
        let updated = await Task { await NewsUpdater.update(current, force: force) }.value
        if updated != status {
            status = updated
            try? NewsStorage.save(updated)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
