import SwiftData
import SwiftUI
import WidgetKit

/// Bottom navigation: Widgets (opens at launch), Components, Settings.
/// Also keeps the component data that widgets show in sync with the app's lists.
struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ListEntry.sortIndex) private var entries: [ListEntry]
    @Query(sort: \TextComponent.sortIndex) private var texts: [TextComponent]

    private var habitSnapshots: [HabitSnapshot] { entries.map(\.snapshot) }
    private var textSnapshots: [TextSnapshot] { texts.map(\.snapshot) }

    private var components: WidgetComponents {
        WidgetComponents(habits: habitSnapshots.byID, texts: textSnapshots.byID)
    }

    var body: some View {
        TabView {
            NavigationStack {
                ManageWidgetsView()
            }
            .tabItem { Label("Widgets", systemImage: "square.grid.2x2") }

            ComponentsView()
                .tabItem { Label("Components", systemImage: "square.on.square") }

            NavigationStack {
                SettingsView()
            }
            .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .environment(\.widgetComponents, components)
        .onChange(of: habitSnapshots, initial: true) { _, newValue in
            if EntryOrdering.ensureUniqueHabitIDs(entries) {
                try? modelContext.save()
                return // the ids changed, so this runs again with the fixed snapshots
            }
            try? HabitSnapshotStorage.save(newValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: textSnapshots, initial: true) { _, newValue in
            try? TextSnapshotStorage.save(newValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(for: [ListEntry.self, TextComponent.self], inMemory: true)
        .environment(WidgetDesignsModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-designs.json")))
}
