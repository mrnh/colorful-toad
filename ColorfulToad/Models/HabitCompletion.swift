import Foundation
import SwiftData

/// One check-off of a habit on a given day.
@Model
final class HabitCompletion {
    var date: Date
    var habit: Habit?

    init(date: Date) {
        self.date = date
    }
}
