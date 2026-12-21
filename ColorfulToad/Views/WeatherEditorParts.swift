import SwiftUI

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
