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
        DesignEntry(date: .now, design: .sample(name: "Widget"))
    }

    func snapshot(for configuration: SelectWidgetDesignIntent, in context: Context) async -> DesignEntry {
        // The widget gallery shows a sample when nothing is chosen yet.
        let entry = entry(for: configuration)
        if entry.design == nil, context.isPreview {
            return DesignEntry(date: .now, design: WidgetDesignStorage.load().first ?? .sample(name: "Widget"))
        }
        return entry
    }

    func timeline(for configuration: SelectWidgetDesignIntent, in context: Context) async -> Timeline<DesignEntry> {
        // Edits and taps trigger reloads. Besides that, the widget changes when a habit's status
        // resets to open, so there is one entry per upcoming reset.
        // Lets the app draw its previews at this iPhone's real widget size.
        if context.family == .systemMedium { WidgetMetrics.saveMediumSize(context.displaySize) }
        let now = Date.now
        var first = entry(for: configuration, at: now)
        guard let design = first.design else { return Timeline(entries: [first], policy: .never) }
        let ids = design.tiles.map(\.componentID)

        // Weather, GitHub and Duolingo: fetch what's out of date, then come back after the refresh interval.
        let weatherLocations = ids.compactMap { first.components.texts[$0]?.weather?.location }
        let githubUsers = ids.compactMap { first.components.habits[$0]?.githubUsername }.filter { !$0.isEmpty }
        let duolingoUsers = ids.compactMap { first.components.habits[$0]?.duolingoUsername }.filter { !$0.isEmpty }
        var nextWeatherRefresh: Date?
        if !duolingoUsers.isEmpty {
            let updated = await DuolingoUpdater.update(duolingoUsers, in: first.components.duolingo, now: now)
            if updated != first.components.duolingo {
                try? DuolingoStatusStorage.save(updated)
                first.components.duolingo = updated
            }
            nextWeatherRefresh = now.addingTimeInterval(TimeInterval(WeatherSettings.refreshMinutes() * 60))
        }
        if !githubUsers.isEmpty {
            let updated = await GitHubUpdater.update(githubUsers, in: first.components.github, now: now)
            if updated != first.components.github {
                try? GitHubStatusStorage.save(updated)
                first.components.github = updated
            }
            nextWeatherRefresh = now.addingTimeInterval(TimeInterval(WeatherSettings.refreshMinutes() * 60))
        }
        if !weatherLocations.isEmpty {
            WeatherLocationReader.saveWidgetLocationIfAllowed()
            let updated = await WeatherUpdater.update(weatherLocations, in: first.components.weather, now: now)
            if updated != first.components.weather {
                try? WeatherStorage.save(updated)
                first.components.weather = updated
            }
            nextWeatherRefresh = now.addingTimeInterval(TimeInterval(WeatherSettings.refreshMinutes() * 60))
        }

        // Calendar: the list changes when events start or end; new events need a reload.
        if ids.contains(where: { first.components.texts[$0]?.kind == .calendar }) {
            nextWeatherRefresh = nextWeatherRefresh
                ?? now.addingTimeInterval(TimeInterval(WeatherSettings.refreshMinutes() * 60))
        }
        var moments = Set(first.components.upcomingResets(of: ids, after: now, limit: 20))
        if ids.contains(where: { first.components.texts[$0]?.kind == .calendar }) {
            moments.formUnion(CalendarText.changes(first.components.events, after: now))
        }
        // "Now" and "in X hours" change every hour, from the cached hourly forecast.
        if let nextWeatherRefresh {
            for forecast in first.components.weather.values {
                moments.formUnion(forecast.hourStarts(after: now, until: nextWeatherRefresh))
            }
        }
        let later = moments.sorted().prefix(30).map { date in
            var components = first.components
            components.date = date
            return DesignEntry(date: date, design: design, components: components)
        }
        let entries = [first] + later
        if let nextWeatherRefresh { return Timeline(entries: entries, policy: .after(nextWeatherRefresh)) }
        return Timeline(entries: entries, policy: later.isEmpty ? .never : .atEnd)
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

    var body: some View {
        Group {
            if let design = entry.design {
                // Margin "None" zooms the standard grid evenly until it reaches the first
                // edges; text zooms with it.
                GeometryReader { proxy in
                    let isZoomed = design.margin == .none
                    WidgetDesignView(design: design, interaction: .widgetIntent)
                        .environment(\.widgetComponents, entry.components)
                        .environment(\.widgetTextScale, isZoomed
                            ? WidgetMetrics.zoom(widgetSize: proxy.size, standardMargins: systemMargins)
                            : 1)
                        .padding(isZoomed
                            ? WidgetMetrics.noMarginInsets(widgetSize: proxy.size, standardMargins: systemMargins)
                            : systemMargins)
                }
            } else {
                ChooseWidgetPlaceholder()
                    .padding(systemMargins)
            }
        }
        .containerBackground(for: .widget) {
            Rectangle().fill(WidgetBackground.style(entry.design?.backgroundHex ?? ""))
        }
    }
}

/// Shown until a design is picked, or after the picked one was deleted.
private struct ChooseWidgetPlaceholder: View {
    var body: some View {
        HStack(spacing: 16) {
            Image("Frog")
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 90)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("Choose a widget")
                    .font(.headline)
                Text("Touch and hold, then tap Edit Widget.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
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
        .supportedFamilies([.systemMedium])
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
