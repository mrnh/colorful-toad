import SwiftData
import SwiftUI

/// Sheet to add a new entry (`entry == nil`) or rename an existing one.
struct EntryEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: ListEntry?
    let nextSortIndex: Int

    @State private var title: String
    @FocusState private var isTitleFocused: Bool

    init(entry: ListEntry?, nextSortIndex: Int) {
        self.entry = entry
        self.nextSortIndex = nextSortIndex
        _title = State(initialValue: entry?.title ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                    .focused($isTitleFocused)
                    .submitLabel(.done)
                    .onSubmit(save)
            }
            .navigationTitle(entry == nil ? "New Entry" : "Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(EntryOrdering.normalizedTitle(title) == nil)
                }
            }
            .onAppear { isTitleFocused = true }
        }
    }

    private func save() {
        guard let newTitle = EntryOrdering.normalizedTitle(title) else { return }
        if let entry {
            entry.title = newTitle
        } else {
            modelContext.insert(ListEntry(title: newTitle, sortIndex: nextSortIndex))
        }
        dismiss()
    }
}

#Preview {
    EntryEditorView(entry: nil, nextSortIndex: 0)
        .modelContainer(for: ListEntry.self, inMemory: true)
}
