import AppIntents
import CoreLocation
import SwiftUI
import WidgetKit

struct DesignEntry: TimelineEntry {
    let date: Date
    /// `nil` when no design is chosen yet, or the chosen one was deleted.
    let design: WidgetDesign?
    /// The habits and texts the tiles show, as last saved by the app.
    var components: WidgetComponents = .loadSaved()
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DesignEntry {
        DesignEntry(date: .now, design: .sample(name: "Widget", size: WidgetSize(context.family) ?? .medium))
    }

    func snapshot(for configuration: SelectWidgetDesignIntent, in context: Context) async -> DesignEntry {
        // The widget gallery shows a sample when nothing is chosen yet.
        let entry = entry(for: configuration)
        if entry.design == nil, context.isPreview {
            let size = WidgetSize(context.family) ?? .medium
            return DesignEntry(date: .now, design: WidgetDesignStorage.load().first { $0.size == size } ?? .sample(name: "Widget", size: size))
        }
        return entry
    }

    func timeline(for configuration: SelectWidgetDesignIntent, in context: Context) async -> Timeline<DesignEntry> {
        // Edits and taps trigger reloads. Besides that, the widget changes when a habit's status
        // resets to open, so there is one entry per upcoming reset.
        // Lets the app draw its previews at this iPhone's real widget size.
        if let family = WidgetSize(context.family) { WidgetMetrics.saveSize(context.displaySize, for: family) }
        let now = Date.now
        var first = entry(for: configuration, at: now)
        guard let design = first.design else { return Timeline(entries: [first], policy: .never) }
        let ids = design.tiles.map(\.componentID)

        // Weather, GitHub and Duolingo: fetch what's out of date, then come back after the refresh interval.
        let weatherLocations = ids.compactMap { first.components.texts[$0]?.weather?.location }
        let githubUsers = ids.compactMap { first.components.habits[$0]?.githubUsername }.filter { !$0.isEmpty }
        let duolingoUsers = ids.compactMap { first.components.habits[$0]?.duolingoUsername }.filter { !$0.isEmpty }
        let hasNews = ids.contains { first.components.texts[$0]?.kind == .news }
        let hasOnlineData = !weatherLocations.isEmpty || !githubUsers.isEmpty || !duolingoUsers.isEmpty || hasNews
        var nextRefresh: Date?
        if hasOnlineData {
            nextRefresh = now.addingTimeInterval(TimeInterval(WeatherSettings.refreshMinutes() * 60))
            // News: every 15 minutes, however long the refresh interval in Settings is.
            if hasNews, let next = nextRefresh {
                nextRefresh = min(next, now.addingTimeInterval(TimeInterval(NewsUpdater.refreshMinutes * 60)))
            }
            if WidgetTap.isRecent(at: now) {
                // A habit was just tapped: show it now, and fetch what's out of date a bit later.
                if isOutdated(first.components, weather: weatherLocations, github: githubUsers, duolingo: duolingoUsers, now: now)
                    || (hasNews && NewsUpdater.needsUpdate(first.components.news, now: now)) {
                    nextRefresh = now.addingTimeInterval(WidgetTap.catchUpDelay)
                }
            } else {
                await fetchOnlineData(for: &first.components, weather: weatherLocations, github: githubUsers, duolingo: duolingoUsers, news: hasNews, now: now)
            }
        }

        // Calendar: the list changes when events start or end; new events need a reload.
        if ids.contains(where: { first.components.texts[$0]?.kind == .calendar }) {
            nextRefresh = nextRefresh
                ?? now.addingTimeInterval(TimeInterval(WeatherSettings.refreshMinutes() * 60))
        }
        var moments = Set(first.components.upcomingResets(of: ids, after: now, limit: 20))
        if ids.contains(where: { first.components.texts[$0]?.kind == .calendar }) {
            moments.formUnion(CalendarText.changes(first.components.events, after: now))
        }
        // "Now" and "in X hours" change every hour, from the cached hourly forecast.
        if let nextRefresh {
            for forecast in first.components.weather.values {
                moments.formUnion(forecast.hourStarts(after: now, until: nextRefresh))
            }
        }
        let later = moments.sorted().prefix(30).map { date in
            var components = first.components
            components.date = date
            return DesignEntry(date: date, design: design, components: components)
        }
        let entries = [first] + later
        if let nextRefresh { return Timeline(entries: entries, policy: .after(nextRefresh)) }
        return Timeline(entries: entries, policy: later.isEmpty ? .never : .atEnd)
    }

    private func isOutdated(
        _ components: WidgetComponents, weather: [WeatherLocation], github: [String], duolingo: [String], now: Date
    ) -> Bool {
        let minutes = WeatherSettings.refreshMinutes()
        let current = WeatherSettings.currentCoordinates()
        return weather.contains { location in
            guard let point = WeatherUpdater.coordinates(for: location, current: current) else { return false }
            return WeatherUpdater.needsUpdate(components.weather[location.key], latitude: point.latitude,
                                              longitude: point.longitude, now: now, refreshMinutes: minutes)
        } || github.contains {
            GitHubUpdater.needsUpdate(components.github[GitHubContributions.normalized($0)], now: now, refreshMinutes: minutes)
        } || duolingo.contains {
            DuolingoUpdater.needsUpdate(components.duolingo[DuolingoStreak.key($0)], now: now, refreshMinutes: minutes)
        }
    }

    /// Fetches what's out of date, all services at the same time, and saves it for the app.
    private func fetchOnlineData(
        for components: inout WidgetComponents, weather: [WeatherLocation], github: [String], duolingo: [String],
        news: Bool = false, now: Date
    ) async {
        if !weather.isEmpty { WeatherLocationReader.saveWidgetLocationIfAllowed() }
        let cached = components
        async let newWeather = WeatherUpdater.update(weather, in: cached.weather, now: now)
        async let newGitHub = GitHubUpdater.update(github, in: cached.github, now: now)
        async let newDuolingo = DuolingoUpdater.update(duolingo, in: cached.duolingo, now: now)
        async let newNews = news ? NewsUpdater.update(cached.news, now: now) : cached.news
        components.weather = await newWeather
        components.github = await newGitHub
        components.duolingo = await newDuolingo
        components.news = await newNews
        if components.weather != cached.weather { try? WeatherStorage.save(components.weather) }
        if components.github != cached.github { try? GitHubStatusStorage.save(components.github) }
        if components.duolingo != cached.duolingo { try? DuolingoStatusStorage.save(components.duolingo) }
        if components.news != cached.news { try? NewsStorage.save(components.news) }
        // A habit may have been tapped while this was waiting for the internet.
        components.lastDone = HabitStatusStorage.load()
    }

    private func entry(for configuration: SelectWidgetDesignIntent, at date: Date = .now) -> DesignEntry {
        let design = configuration.design.flatMap { chosen in
            WidgetDesignStorage.load().first { $0.id == chosen.id }
        }
        return DesignEntry(date: date, design: design, components: .loadSaved(at: date))
    }
}

struct ColorfulToadWidgetView: View {
    let entry: DesignEntry
    /// The system's usual margins; applied by hand because they're turned off for "None".
    @Environment(\.widgetContentMargins) private var systemMargins
    @Environment(\.widgetFamily) private var widgetFamily

    private var family: WidgetSize { WidgetSize(widgetFamily) ?? .medium }

    var body: some View {
        Group {
            if let design = entry.design, design.size == family {
                // Margin "None" zooms the standard grid evenly until it reaches the first
                // edges; text zooms with it.
                GeometryReader { proxy in
                    let isZoomed = design.margin == .none
                    let standard = standardMargins(widgetSize: proxy.size)
                    WidgetDesignView(design: design, interaction: .widgetIntent)
                        .environment(\.widgetComponents, entry.components)
                        // Headlines open their article.
                        .environment(\.opensLinks, true)
                        .environment(\.widgetTextScale, isZoomed
                            ? WidgetMetrics.zoom(widgetSize: proxy.size, standardMargins: standard)
                            : 1)
                        .padding(isZoomed
                            ? WidgetMetrics.noMarginInsets(widgetSize: proxy.size, standardMargins: standard)
                            : standard)
                }
            } else if let design = entry.design {
                // A design of another size was picked.
                ChooseWidgetPlaceholder(family: family, wrongSize: design.size)
                    .padding(systemMargins)
            } else {
                ChooseWidgetPlaceholder(family: family)
                    .padding(systemMargins)
            }
        }
        .containerBackground(for: .widget) {
            Rectangle().fill(WidgetBackground.style(entry.design?.backgroundHex ?? ""))
        }
    }
}

extension ColorfulToadWidgetView {
    /// Medium: the system margins. Small and large: cells as on this iPhone's medium widget,
    /// the grid centered.
    func standardMargins(widgetSize: CGSize) -> EdgeInsets {
        guard family != .medium else { return systemMargins }
        let medium = WidgetMetrics.hasMediumSize()
            ? WidgetMetrics.mediumSize()
            : WidgetMetrics.estimatedMediumSize(from: widgetSize, family: family)
        return WidgetMetrics.standardInsets(for: family, widgetSize: widgetSize, medium: medium, margins: systemMargins)
    }
}

extension WidgetSize {
    init?(_ family: WidgetFamily) {
        switch family {
        case .systemSmall: self = .small
        case .systemMedium: self = .medium
        case .systemLarge: self = .large
        default: return nil
        }
    }
}

/// Shown until a design is picked, after the picked one was deleted, or when one of another
/// size was picked.
private struct ChooseWidgetPlaceholder: View {
    var family: WidgetSize = .medium
    var wrongSize: WidgetSize?

    private var title: String {
        wrongSize == nil ? "Choose a widget" : "Choose a \(family.iconGrid) widget"
    }

    private var hint: String {
        if let wrongSize {
            return "This one is \(wrongSize.iconGrid). Touch and hold, then tap Edit Widget."
        }
        return "Touch and hold, then tap Edit Widget."
    }

    var body: some View {
        if family == .small {
            VStack(alignment: .leading, spacing: 4) {
                Image("Frog")
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 44)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(hint)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 16) {
                Image("Frog")
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 90)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                    Text(hint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

struct ColorfulToadWidget: Widget {
    let kind = "ColorfulToadWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectWidgetDesignIntent.self, provider: Provider()) { entry in
            ColorfulToadWidgetView(entry: entry)
        }
        .configurationDisplayName("Colorful Toad")
        .description("Shows one of the widgets you designed in the app.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        // Margins are applied per design (Default or None) in ColorfulToadWidgetView.
        .contentMarginsDisabled()
    }
}

@main
struct ColorfulToadWidgetBundle: WidgetBundle {
    var body: some Widget {
        ColorfulToadWidget()
    }
}

#Preview(as: .systemMedium) {
    ColorfulToadWidget()
} timeline: {
    DesignEntry(date: .now, design: .sample(name: "Widget"))
    DesignEntry(date: .now, design: nil)
}

/// The widget's own look at the iPhone's position, when the user allowed location for widgets.
/// Otherwise the position the app saved last is used.
enum WeatherLocationReader {
    static func saveWidgetLocationIfAllowed() {
        let manager = CLLocationManager()
        guard manager.isAuthorizedForWidgetUpdates, let location = manager.location else { return }
        WeatherSettings.saveCurrentCoordinates(
            latitude: location.coordinate.latitude, longitude: location.coordinate.longitude
        )
    }
}
