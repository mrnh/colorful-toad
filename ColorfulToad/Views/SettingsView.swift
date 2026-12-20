import SwiftUI

/// Empty for now; options will be added later.
struct SettingsView: View {
    var body: some View {
        List {}
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
