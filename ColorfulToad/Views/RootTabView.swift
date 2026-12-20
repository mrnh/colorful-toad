import SwiftUI

/// Bottom navigation: Habits, Widgets, Settings.
struct RootTabView: View {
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
    }
}

#Preview {
    RootTabView()
        .modelContainer(for: ListEntry.self, inMemory: true)
        .environment(WidgetDesignsModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-designs.json")))
}
