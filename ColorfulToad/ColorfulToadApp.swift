import SwiftData
import SwiftUI
import UIKit

@main
struct ColorfulToadApp: App {
    @State private var widgetDesigns = WidgetDesignsModel()
    @State private var habitStatus = HabitStatusModel()
    @State private var weather = WeatherModel()
    @State private var github = GitHubModel()
    @State private var duolingo = DuolingoModel()
    @State private var calendar = CalendarModel()
    @State private var news = NewsModel()
    @Environment(\.scenePhase) private var scenePhase
    private let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: ListEntry.self, TextComponent.self)
        } catch {
            fatalError("Could not open the app's data: \(error)")
        }
        // Before anything reads the components: sizes from the 8 × 4 grid → 16 × 8.
        GridSizeMigration.migrateIfNeeded(context: ModelContext(container))
        // Own pictures got bigger at 100 % (0.29.1): scaled-up ones keep their look.
        CustomIconSizeMigration.migrateIfNeeded(context: ModelContext(container))
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(widgetDesigns)
                .environment(habitStatus)
                .environment(weather)
                .environment(github)
                .environment(duolingo)
                .environment(calendar)
                .environment(news)
                // If iOS opens the app with a widget's link (Calendar, a news article)
                // instead of opening it directly, pass it on.
                .onOpenURL { url in
                    if WidgetLinkForwarding.shouldForward(url) { UIApplication.shared.open(url) }
                }
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                widgetDesigns.reload()
                habitStatus.reload()
            }
        }
    }
}
