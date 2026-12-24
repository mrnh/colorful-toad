import SwiftUI
import WidgetKit

/// The in-app accent color chosen in Settings. Widgets on the home screen don't use it.
enum AccentColorSetting {
    static let key = "accentColorHex"

    /// The custom color, or the app's green (asset "AccentColor") when `hex` is empty.
    static func color(for hex: String) -> Color {
        hex.isEmpty ? Color.accentColor : HexColor.color(from: hex)
    }
}

/// App settings: accent color and the app version.
struct SettingsView: View {
    @AppStorage(AccentColorSetting.key) private var accentHex = ""
    @AppStorage(WeatherSettings.refreshKey, store: WeatherSettings.sharedDefaults)
    private var weatherRefreshMinutes = WeatherSettings.defaultRefreshMinutes

    var body: some View {
        List {
            Section {
                ColorWithDefault(title: "Accent color", hex: $accentHex, defaultColor: Color.accentColor)
            } footer: {
                Text("Used for buttons and highlights in the app. Widgets keep their own colors.")
            }

            Section {
                Picker("Refresh every", selection: $weatherRefreshMinutes) {
                    ForEach(WeatherSettings.refreshChoices, id: \.self) { minutes in
                        Text(minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h").tag(minutes)
                    }
                }
                .onChange(of: weatherRefreshMinutes) {
                    WidgetCenter.shared.reloadAllTimelines()
                }
                Link("Weather data by Open-Meteo.com", destination: URL(string: "https://open-meteo.com/")!)
            } header: {
                Text("Weather, GitHub and Duolingo")
            } footer: {
                Text("How often weather, GitHub and Duolingo components are checked. iOS decides when widgets may update and can delay a refresh. The app checks again whenever it opens.")
            }

            Section {
                Text(AppVersion.label)
                    .foregroundStyle(.secondary)
            }
        }
        .frogTitle("Settings")
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
