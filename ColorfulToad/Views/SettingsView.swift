import SwiftUI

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

    var body: some View {
        List {
            Section {
                ColorWithDefault(title: "Accent color", hex: $accentHex, defaultColor: Color.accentColor)
            } footer: {
                Text("Used for buttons and highlights in the app. Widgets keep their own colors.")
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
