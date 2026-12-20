import SwiftData
import SwiftUI
import WidgetKit

/// Bottom navigation: Habits, Widgets, Settings.
/// Also keeps the habit data that widgets show in sync with the habits list.
struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ListEntry.sortIndex) private var entries: [ListEntry]

    private var snapshots: [HabitSnapshot] { entries.map(\.snapshot) }

    var body: some View {
        TabView {
            EntryListView()
                .tabItem { Label("Habits", systemImage: "checklist") }

            NavigationStack {
                ManageWidgetsView()
            }
            .tabItem { Label("Widgets", systemImage: "square.grid.2x2") }

            NavigationStack {
                SettingsView()
            }
            .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .environment(\.habitSnapshots, snapshots.byID)
        .onChange(of: snapshots, initial: true) { _, newValue in
            if EntryOrdering.ensureUniqueHabitIDs(entries) {
                try? modelContext.save()
                return // the ids changed, so this runs again with the fixed snapshots
            }
            try? HabitSnapshotStorage.save(newValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(for: ListEntry.self, inMemory: true)
        .environment(WidgetDesignsModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-designs.json")))
}
