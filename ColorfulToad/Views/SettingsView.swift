import SwiftUI

struct SettingsView: View {
    var body: some View {
        List {
            NavigationLink("Manage widgets") {
                ManageWidgetsView()
            }
        }
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
