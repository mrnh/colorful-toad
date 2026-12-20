import SwiftUI

/// Empty for now; options will be added later.
struct SettingsView: View {
    var body: some View {
        List {}
            .navigationTitle("Settings")
            .toolbarTitleDisplayMode(.inlineLarge)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
