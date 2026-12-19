import SwiftData
import SwiftUI

@main
struct ColorfulToadApp: App {
    var body: some Scene {
        WindowGroup {
            EntryListView()
        }
        .modelContainer(for: ListEntry.self)
    }
}
