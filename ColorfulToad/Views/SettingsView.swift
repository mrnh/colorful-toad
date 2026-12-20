import SwiftUI

/// App settings. For now it only shows the app version.
struct SettingsView: View {
    var body: some View {
        List {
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
