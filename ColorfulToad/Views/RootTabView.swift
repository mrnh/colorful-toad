import SwiftData
import SwiftUI
import WidgetKit

/// Bottom navigation: Widgets (opens at launch), Components, Settings.
/// Also keeps the component data that widgets show in sync with the app's lists.
struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ListEntry.sortIndex) private var entries: [ListEntry]
    @Query(sort: \TextComponent.sortIndex) private var texts: [TextComponent]
    @Environment(HabitStatusModel.self) private var habitStatus
    @Environment(WeatherModel.self) private var weather
    @Environment(GitHubModel.self) private var github
    @Environment(DuolingoModel.self) private var duolingo
    @Environment(NewsModel.self) private var news
    @Environment(CalendarModel.self) private var calendar
    /// The moment statuses are shown for; moves forward at each habit's reset time.
    @State private var statusDate = Date.now
    @Environment(\.scenePhase) private var scenePhase
    /// Settings → Accent color; empty = the app's green.
    @AppStorage(AccentColorSetting.key) private var accentHex = ""

    private var habitSnapshots: [HabitSnapshot] { entries.map(\.snapshot) }
    private var textSnapshots: [TextSnapshot] { texts.map(\.snapshot) }

    private var components: WidgetComponents {
        WidgetComponents(
            habits: habitSnapshots.byID, texts: textSnapshots.byID,
            lastDone: habitStatus.lastDone, date: statusDate, weather: weather.forecasts,
            github: github.statuses, duolingo: duolingo.statuses, events: calendar.events,
            hasCalendarAccess: calendar.hasAccess, news: news.status
        )
    }

    private var hasCalendarComponent: Bool { textSnapshots.contains { $0.kind == .calendar } }
    private var hasNewsComponent: Bool { textSnapshots.contains { $0.kind == .news } }

    /// The users of the GitHub components.
    private var githubUsers: [String] {
        habitSnapshots.compactMap(\.githubUsername).filter { !$0.isEmpty }
    }

    /// The users of the Duolingo components.
    private var duolingoUsers: [String] {
        habitSnapshots.compactMap(\.duolingoUsername).filter { !$0.isEmpty }
    }

    /// The places the weather components show.
    private var weatherLocations: [WeatherLocation] {
        textSnapshots.compactMap(\.weather)
            .map(\.location)
    }

    private var nextReset: Date? {
        habitSnapshots.compactMap { $0.nextReset(after: statusDate) }.min()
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
        // In-app accent only; widgets don't use it.
        .tint(AccentColorSetting.color(for: accentHex))
        .onChange(of: habitSnapshots, initial: true) { _, newValue in
            if EntryOrdering.ensureUniqueHabitIDs(entries) {
                try? modelContext.save()
                return // the ids changed, so this runs again with the fixed snapshots
            }
            try? HabitSnapshotStorage.save(newValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
        // While the app is open, refresh the statuses when the next habit resets to open.
        .task(id: nextReset) {
            statusDate = .now
            guard let nextReset else { return }
            let delay = nextReset.timeIntervalSinceNow
            if delay > 0 {
                try? await Task.sleep(for: .seconds(delay + 1))
            }
            if !Task.isCancelled { statusDate = .now }
        }
        .onChange(of: habitStatus.lastDone) {
            statusDate = .now
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                statusDate = .now
                Task { await weather.refresh(weatherLocations) }
                Task { await github.refresh(githubUsers) }
                Task { await duolingo.refresh(duolingoUsers) }
                if hasNewsComponent { Task { await news.refresh() } }
                calendar.reload()
            }
        }
        // New or changed weather components get their forecast right away.
        .task(id: weatherLocations) {
            await weather.refresh(weatherLocations)
        }
        .task(id: githubUsers) {
            await github.refresh(githubUsers)
        }
        .task(id: duolingoUsers) {
            await duolingo.refresh(duolingoUsers)
        }
        .task(id: hasNewsComponent) {
            if hasNewsComponent { await news.refresh() }
        }
        // Calendar components need access; ask once there is one.
        .task(id: hasCalendarComponent) {
            if hasCalendarComponent { await calendar.requestAccess() }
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
        .environment(HabitStatusModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-status.json")))
        .environment(WeatherModel())
        .environment(GitHubModel())
        .environment(DuolingoModel())
        .environment(CalendarModel())
        .environment(NewsModel())
}
