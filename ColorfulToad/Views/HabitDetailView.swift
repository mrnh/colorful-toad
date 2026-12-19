import SwiftData
import SwiftUI

struct HabitDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var habit: Habit

    /// How many past days the history strip shows.
    private let historyLength = 14

    var body: some View {
        Form {
            Section {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Text(habit.emoji)
                            .font(.system(size: 56))
                        Text("\(habit.currentStreak())-day streak")
                            .font(.headline)
                        Text("\(habit.completions.count) completions total")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .listRowBackground(habit.color.color.opacity(0.15))
            }

            Section("Last \(historyLength) days") {
                HistoryStrip(habit: habit, days: historyLength)
            }

            Section("Edit") {
                TextField("Name", text: $habit.name)
                TextField("Emoji", text: $habit.emoji)
                Picker("Color", selection: $habit.color) {
                    ForEach(HabitColor.allCases) { option in
                        Label(option.displayName, systemImage: "circle.fill")
                            .tint(option.color)
                            .tag(option)
                    }
                }
            }
        }
        .navigationTitle(habit.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A row of circles, one per day, oldest on the left. Tap a day to toggle it.
private struct HistoryStrip: View {
    @Environment(\.modelContext) private var modelContext
    let habit: Habit
    let days: Int

    private var dates: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<days).reversed().compactMap {
            calendar.date(byAdding: .day, value: -$0, to: today)
        }
    }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 10) {
            ForEach(dates, id: \.self) { date in
                let isDone = habit.isCompleted(on: date)
                Button {
                    habit.toggleCompletion(on: date, in: modelContext)
                } label: {
                    VStack(spacing: 4) {
                        Circle()
                            .fill(isDone ? habit.color.color : Color.secondary.opacity(0.2))
                            .frame(width: 28, height: 28)
                        Text(date, format: .dateTime.weekday(.narrow))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month()))
                .accessibilityValue(isDone ? "Done" : "Not done")
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        HabitDetailView(habit: PreviewData.sampleHabit)
    }
    .modelContainer(PreviewData.container)
}
