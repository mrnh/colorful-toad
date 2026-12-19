import SwiftData
import SwiftUI

@main
struct ColorfulToadApp: App {
    @State private var widgetDesigns = WidgetDesignsModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            EntryListView()
                .environment(widgetDesigns)
        }
        .modelContainer(for: ListEntry.self)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { widgetDesigns.reload() }
        }
    }
}
