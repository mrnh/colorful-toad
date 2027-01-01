import Foundation
import Observation
import WidgetKit

/// The app's view of when each habit was last marked done. Shared with the widget through
/// a file in the App Group, so taps on the home screen show up here and the other way round.
@MainActor
@Observable
final class HabitStatusModel {
    private(set) var lastDone: [UUID: Date]
    private(set) var streaks: [UUID: HabitStreak]
    private let url: URL
    private let reloadWidgets: () -> Void

    init(
        url: URL = HabitStatusStorage.defaultURL,
        reloadWidgets: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    ) {
        self.url = url
        self.reloadWidgets = reloadWidgets
        self.lastDone = HabitStatusStorage.load(from: url)
        self.streaks = HabitStreakStorage.load(from: HabitStreakStorage.url(nextTo: url))
    }

    /// Periods in a row the habit was done (see `HabitStreaks`).
    func streak(_ habit: HabitSnapshot, at date: Date = .now) -> Int {
        HabitStreaks.count(streaks[habit.id], habit: habit, lastDone: lastDone[habit.id], at: date)
    }

    /// Picks up habits tapped on the home screen while the app was in the background.
    func reload() {
        // Unreadable right now: keep what is known.
        guard let stored = try? HabitStatusStorage.read(from: url) else { return }
        if stored != lastDone { lastDone = stored }
        let storedStreaks = HabitStreakStorage.load(from: HabitStreakStorage.url(nextTo: url))
        if storedStreaks != streaks { streaks = storedStreaks }
    }

    func isDone(_ habit: HabitSnapshot, at date: Date = .now) -> Bool {
        habit.isDone(lastDone: lastDone[habit.id], at: date)
    }

    /// Open → done, done → open, for every widget that shows the habit.
    func toggle(_ habit: HabitSnapshot, now: Date = .now) {
        reload() // don't overwrite a tap made on the home screen in the meantime
        try? HabitStatusStorage.toggle(habit, now: now, at: url)
        reload()
        reloadWidgets()
    }
}
