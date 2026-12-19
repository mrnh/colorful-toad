import SwiftData
import SwiftUI

struct HabitRowView: View {
    @Environment(\.modelContext) private var modelContext
    let habit: Habit

    var body: some View {
        let isDoneToday = habit.isCompleted(on: .now)
        let streak = habit.currentStreak()

        HStack(spacing: 12) {
            Text(habit.emoji)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(habit.color.color.opacity(0.2), in: .circle)

            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.headline)
                if streak > 0 {
                    Text("🔥 \(streak)-day streak")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                withAnimation {
                    habit.toggleCompletion(in: modelContext)
                }
            } label: {
                Image(systemName: isDoneToday ? "checkmark.circle.fill" : "circle")
                    .font(.title)
                    .foregroundStyle(isDoneToday ? habit.color.color : .secondary)
                    .contentTransition(.symbolEffect(.replace))
            }
            // Keeps the button tappable on its own inside a NavigationLink row.
            .buttonStyle(.borderless)
            .accessibilityLabel(isDoneToday ? "Mark \(habit.name) as not done" : "Mark \(habit.name) as done")
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    List {
        HabitRowView(habit: PreviewData.sampleHabit)
    }
    .modelContainer(PreviewData.container)
}
