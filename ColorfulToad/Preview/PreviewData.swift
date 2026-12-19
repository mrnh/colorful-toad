import Foundation
import SwiftData

/// Sample data for SwiftUI previews. Not used by the running app.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        do {
            let container = try ModelContainer(
                for: Habit.self, HabitCompletion.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
            insertSamples(into: container.mainContext)
            return container
        } catch {
            fatalError("Failed to create preview container: \(error)")
        }
    }()

    static var sampleHabit: Habit {
        let descriptor = FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.createdAt)])
        return (try? container.mainContext.fetch(descriptor).first) ?? Habit(name: "Sample")
    }

    private static func insertSamples(into context: ModelContext) {
        let calendar = Calendar.current
        let samples: [(String, String, HabitColor, [Int])] = [
            ("Drink water", "💧", .blue, [0, 1, 2, 3, 5]),
            ("Read 10 pages", "📚", .orange, [1, 2]),
            ("Stretch", "🧘", .mint, []),
        ]
        for (offset, sample) in samples.enumerated() {
            let created = calendar.date(byAdding: .second, value: offset, to: .now) ?? .now
            let habit = Habit(name: sample.0, emoji: sample.1, color: sample.2, createdAt: created)
            context.insert(habit)
            for daysAgo in sample.3 {
                let date = calendar.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
                let completion = HabitCompletion(date: date)
                context.insert(completion)
                habit.completions.append(completion)
            }
        }
    }
}
