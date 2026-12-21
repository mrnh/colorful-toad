import SwiftData
import SwiftUI

@main
struct ColorfulToadApp: App {
    @State private var widgetDesigns = WidgetDesignsModel()
    @State private var habitStatus = HabitStatusModel()
    @State private var weather = WeatherModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(widgetDesigns)
                .environment(habitStatus)
                .environment(weather)
        }
        .modelContainer(for: [ListEntry.self, TextComponent.self])
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                widgetDesigns.reload()
                habitStatus.reload()
            }
        }
    }
}
