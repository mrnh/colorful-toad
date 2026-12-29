import EventKit
import SwiftUI
import UIKit

/// Weather and Icon sections of the weather component editor.
struct WeatherOptionsSections: View {
    @Binding var options: WeatherOptions

    var body: some View {
        Section {
            NavigationLink {
                WeatherLocationPicker(location: $options.location)
            } label: {
                LabeledContent("Location", value: options.location.displayName)
            }
            Picker("Time", selection: $options.timeframe) {
                ForEach(WeatherTimeframe.allCases) { timeframe in
                    Text(timeframe.displayName).tag(timeframe)
                }
            }
            Picker("Text", selection: $options.format) {
                ForEach(WeatherTextFormat.allCases) { format in
                    Text(WeatherText.text(.sample, format: format)).tag(format)
                }
            }
        } header: {
            Text("Weather")
        } footer: {
            Text("Examples show 10 °C, rainy, low 8°, high 14°. For whole days, the temperature is the day's high.")
        }

        Section("Icon") {
            Picker("Position", selection: $options.iconPosition) {
                ForEach(WeatherIconPosition.allCases) { position in
                    Text(position.displayName).tag(position)
                }
            }
            if options.iconPosition != .iconOnly {
                Toggle("Show icon", isOn: $options.showsIcon)
            }
            if options.showsIcon || options.iconPosition == .iconOnly {
                ScaleSlider(title: "Icon size", value: $options.iconScale,
                            range: WeatherOptions.iconScaleRange, defaultValue: WeatherOptions().iconScale)
                ColorWithDefault(title: "Icon color", hex: $options.iconColorHex, defaultColor: .yellow)
                Toggle("Outline", isOn: $options.showsIconOutline)
            }
        }
    }
}

/// Pick "Current location" or search for a place (Open-Meteo's place search).
struct WeatherLocationPicker: View {
    @Binding var location: WeatherLocation
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [WeatherLocation] = []
    @State private var isSearching = false
    @State private var failed = false
    @State private var isSearchPresented = false

    var body: some View {
        List {
            Section {
                row(.current, title: "Current location", systemImage: "location.fill")
                if !location.isCurrent {
                    row(location, title: location.name, systemImage: "mappin.and.ellipse")
                }
            } footer: {
                Text("Current location asks for permission to use your location. A fixed place works without it.")
            }

            if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                Section("Places") {
                    if isSearching {
                        ProgressView()
                    } else if failed {
                        Text("Search failed. Check the internet connection.")
                            .foregroundStyle(.secondary)
                    } else if results.isEmpty {
                        Text("No places found.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(results, id: \.self) { place in
                            row(place, title: place.name, systemImage: "mappin.and.ellipse")
                        }
                    }
                }
            }
        }
        .searchable(text: $query, isPresented: $isSearchPresented, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search for a city")
        .navigationTitle("Location")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: query) {
            let trimmed = query.trimmingCharacters(in: .whitespaces)
            guard trimmed.count >= 2 else { results = []; return }
            // Wait for a short typing pause before asking the server.
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            isSearching = true
            defer { isSearching = false }
            do {
                results = try await WeatherService.searchPlaces(trimmed)
                failed = false
            } catch {
                if !Task.isCancelled { failed = true }
            }
        }
    }

    private func row(_ place: WeatherLocation, title: String, systemImage: String) -> some View {
        Button {
            location = place
            // Close the search field and keyboard first; otherwise they stay on the editor.
            isSearchPresented = false
            query = ""
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            dismiss()
        } label: {
            HStack {
                Label(title, systemImage: systemImage)
                    .foregroundStyle(.primary)
                Spacer()
                if place == location {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                }
            }
        }
    }
}

/// Events and Calendars sections of the calendar component editor.
struct CalendarOptionsSections: View {
    @Binding var options: CalendarOptions
    @Environment(CalendarModel.self) private var calendar
    @Environment(\.openURL) private var openURL

    var body: some View {
        if !calendar.hasAccess {
            Section {
                if calendar.status == .notDetermined {
                    Button("Allow calendar access") {
                        Task { await calendar.requestAccess() }
                    }
                } else {
                    Button("Open Settings to allow access") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
            } footer: {
                Text("Colorful Toad needs full access to your calendars to show upcoming events.")
            }
        }

        Section {
            Picker("Layout", selection: $options.layout) {
                ForEach(CalendarLayout.allCases) { layout in
                    Text(layout.displayName).tag(layout)
                }
            }
            if options.layout != .nextEvent {
                Stepper(value: $options.maxEvents, in: CalendarOptions.eventCountRange) {
                    LabeledContent(options.layout == .todayTomorrow ? "Events per day" : "Events", value: "\(options.maxEvents)")
                }
            }
            Toggle("All-day events", isOn: $options.includesAllDay)
            if options.layout == .todayTomorrow {
                Toggle("Divider line", isOn: $options.showsDivider)
            }
        } header: {
            Text("Events")
        } footer: {
            Text(options.layout.footer)
        }

        if calendar.hasAccess && !calendar.calendars.isEmpty {
            Section("Calendars") {
                ForEach(calendar.calendars) { info in
                    Toggle(isOn: included(info.id)) {
                        Label {
                            Text(info.title)
                        } icon: {
                            Circle()
                                .fill(HexColor.color(from: info.colorHex))
                                .frame(width: 12, height: 12)
                        }
                    }
                }
            }
        }
    }

    private func included(_ id: String) -> Binding<Bool> {
        Binding {
            !options.excludedCalendarIDs.contains(id)
        } set: { isOn in
            options.excludedCalendarIDs.removeAll { $0 == id }
            if !isOn { options.excludedCalendarIDs.append(id) }
        }
    }
}
