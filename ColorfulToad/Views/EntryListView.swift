import SwiftData
import SwiftUI

/// Main screen: a list the user can add to and edit. Deleting (with confirmation) and
/// reordering are only available after tapping Edit.
struct EntryListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ListEntry.sortIndex) private var entries: [ListEntry]

    @State private var isAddingEntry = false
    @State private var entryBeingEdited: ListEntry?
    @State private var entryPendingDeletion: ListEntry?
    @State private var editMode: EditMode = .inactive

    private var isEditing: Bool { editMode.isEditing }

    var body: some View {
        NavigationStack {
            List {
                ForEach(entries) { entry in
                    Button {
                        entryBeingEdited = entry
                    } label: {
                        HStack(spacing: 12) {
                            EntryBadge(iconName: entry.iconName, shape: entry.shape, color: HexColor.color(from: entry.colorHex))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.title)
                                    .foregroundStyle(.primary)
                                Text("\(entry.recurrence.summary()) · \(entry.containerWidth)×\(entry.containerHeight)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if isEditing {
                                Button {
                                    withAnimation { duplicate(entry) }
                                } label: {
                                    Image(systemName: "plus.square.on.square")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Duplicate \(entry.title)")
                            }
                        }
                    }
                    .tint(.primary)
                }
                // Delete and reorder only in edit mode: no swipe-to-delete, no long-press drag.
                .onDelete(perform: isEditing ? askToDelete : nil)
                .onMove(perform: isEditing ? move : nil)
            }
            .environment(\.editMode, $editMode)
            .safeAreaInset(edge: .bottom) {
                Text(AppVersion.label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .overlay {
                if entries.isEmpty {
                    ContentUnavailableView("No entries yet", systemImage: "list.bullet", description: Text("Tap + to add one."))
                }
            }
            .frogTitle("Habits")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !entries.isEmpty || isEditing {
                        Button(isEditing ? "Done" : "Edit") {
                            withAnimation { editMode = isEditing ? .inactive : .active }
                        }
                        .fontWeight(isEditing ? .semibold : .regular)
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
                        // Write now: autosave can lose the change if the app is closed right after.
                        try? modelContext.save()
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

    private func askToDelete(at offsets: IndexSet) {
        // Ask first; the alert does the deleting.
        if let index = offsets.first {
            entryPendingDeletion = entries[index]
        }
    }

    private func duplicate(_ entry: ListEntry) {
        let copy = EntryOrdering.makeDuplicate(of: entry, in: entries)
        modelContext.insert(copy)
        try? modelContext.save()
    }

    private func move(from source: IndexSet, to destination: Int) {
        EntryOrdering.move(entries, fromOffsets: source, toOffset: destination)
        try? modelContext.save()
    }
}

#Preview("With entries") {
    let container = try! ModelContainer(for: ListEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let samples: [(String, String, EntryShape, String)] = [
        ("Drink water", "drop.fill", .circle, "#0A84FF"),
        ("Read", "book.fill", .hexagon, "#FF9F0A"),
        ("Walk", "figure.walk", .triangle, "#34C759"),
    ]
    for (index, sample) in samples.enumerated() {
        container.mainContext.insert(ListEntry(title: sample.0, sortIndex: index, iconName: sample.1, shape: sample.2, colorHex: sample.3))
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
