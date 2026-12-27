import Foundation

/// Refresh requests that arrive while another refresh is running, so none is lost.
struct RefreshQueue<Item: Hashable> {
    /// Item → whether it must be fetched even if it isn't out of date.
    private var waiting: [Item: Bool] = [:]

    mutating func add(_ items: [Item], force: Bool) {
        for item in items { waiting[item] = force || (waiting[item] ?? false) }
    }

    /// Everything that is waiting, or `nil`. Items in `tried` were just checked: they are left
    /// out unless they were forced (e.g. by a tap).
    mutating func next(tried: [Item] = []) -> (items: [Item], force: Bool)? {
        let due = waiting.filter { $0.value || !tried.contains($0.key) }
        waiting = [:]
        guard !due.isEmpty else { return nil }
        return (Array(due.keys), due.values.contains(true))
    }
}
