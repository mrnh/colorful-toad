import SwiftData
import SwiftUI

/// Main screen: a list the user can add to, edit, delete from (with confirmation) and reorder.
struct EntryListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ListEntry.sortIndex) private var entries: [ListEntry]

    @State private var isAddingEntry = false
    @State private var entryBeingEdited: ListEntry?
    @State private var entryPendingDeletion: ListEntry?

    var body: some View {
        NavigationStack {
            List {
                ForEach(entries) { entry in
                    Button {
                        entryBeingEdited = entry
                    } label: {
                        Text(entry.title)
                            .foregroundStyle(.primary)
                    }
                    .tint(.primary)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        // Not role: .destructive, which would remove the row before the user confirms.
                        Button("Delete", systemImage: "trash") {
                            entryPendingDeletion = entry
                        }
                        .tint(.red)
                        Button("Edit", systemImage: "pencil") {
                            entryBeingEdited = entry
                        }
                        .tint(.blue)
                    }
                }
                .onDelete { offsets in
                    // Delete button in edit mode: ask first, delete in the alert.
                    if let index = offsets.first {
                        entryPendingDeletion = entries[index]
                    }
                }
                .onMove { source, destination in
                    EntryOrdering.move(entries, fromOffsets: source, toOffset: destination)
                }
            }
            .overlay {
                if entries.isEmpty {
                    ContentUnavailableView("No entries yet", systemImage: "list.bullet", description: Text("Tap + to add one."))
                }
            }
            .navigationTitle("Colorful Toad")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !entries.isEmpty {
                        EditButton()
                    }
                    Button("Add Entry", systemImage: "plus") {
                        isAddingEntry = true
                    }
                }
            }
            .sheet(isPresented: $isAddingEntry) {
                EntryEditorView(entry: nil, nextSortIndex: EntryOrdering.nextSortIndex(after: entries))
            }
            .sheet(item: $entryBeingEdited) { entry in
                EntryEditorView(entry: entry, nextSortIndex: entry.sortIndex)
            }
            .alert(
                "Delete “\(entryPendingDeletion?.title ?? "")”?",
                isPresented: Binding(
                    get: { entryPendingDeletion != nil },
                    set: { if !$0 { entryPendingDeletion = nil } }
                )
            ) {
                Button("Delete", role: .destructive) {
                    if let entry = entryPendingDeletion {
                        modelContext.delete(entry)
                    }
                    entryPendingDeletion = nil
                }
                Button("Cancel", role: .cancel) {
                    entryPendingDeletion = nil
                }
            } message: {
                Text("This can't be undone.")
            }
        }
    }
}

#Preview("With entries") {
    let container = try! ModelContainer(for: ListEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    for (index, title) in ["First", "Second", "Third"].enumerated() {
        container.mainContext.insert(ListEntry(title: title, sortIndex: index))
    }
    return EntryListView()
        .modelContainer(container)
        .environment(WidgetDesignsModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-designs.json")))
}

#Preview("Empty") {
    EntryListView()
        .modelContainer(for: ListEntry.self, inMemory: true)
        .environment(WidgetDesignsModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-designs.json")))
}
