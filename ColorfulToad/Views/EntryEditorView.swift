import SwiftData
import SwiftUI
import UIKit

/// Sheet to add a new entry (`entry == nil`) or edit an existing one:
/// name, icon, shape, color and time period. Nothing is saved until the user taps Save.
struct EntryEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: ListEntry?
    let nextSortIndex: Int

    @State private var title: String
    @State private var iconName: String
    @State private var shape: EntryShape
    @State private var color: Color
    @State private var schedule: ScheduleDraft
    @FocusState private var isTitleFocused: Bool

    init(entry: ListEntry?, nextSortIndex: Int) {
        self.entry = entry
        self.nextSortIndex = nextSortIndex
        _title = State(initialValue: entry?.title ?? "")
        _iconName = State(initialValue: entry?.iconName ?? EntryIcons.default)
        _shape = State(initialValue: entry?.shape ?? .circle)
        _color = State(initialValue: HexColor.color(from: entry?.colorHex ?? HexColor.default))
        _schedule = State(initialValue: ScheduleDraft(entry?.recurrence ?? .default))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        EntryBadge(iconName: iconName, shape: shape, color: color, size: 72)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("Name") {
                    TextField("Name", text: $title)
                        .focused($isTitleFocused)
                        .submitLabel(.done)
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(EntryIcons.all, id: \.self) { name in
                            Image(systemName: name)
                                .font(.title3)
                                .frame(width: 40, height: 40)
                                .foregroundStyle(name == iconName ? Color.white : Color.primary)
                                .background(name == iconName ? color : Color.secondary.opacity(0.12), in: .rect(cornerRadius: 10))
                                .contentShape(.rect)
                                .onTapGesture { iconName = name }
                                .accessibilityLabel(name)
                                .accessibilityAddTraits(name == iconName ? [.isButton, .isSelected] : .isButton)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Shape") {
                    HStack {
                        ForEach(EntryShape.allCases) { option in
                            VStack(spacing: 6) {
                                option.shape
                                    .fill(option == shape ? color : Color.secondary.opacity(0.3))
                                    .frame(width: 36, height: 36)
                                Text(option.displayName)
                                    .font(.caption2)
                                    .foregroundStyle(option == shape ? .primary : .secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(.rect)
                            .onTapGesture { shape = option }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(option.displayName)
                            .accessibilityAddTraits(option == shape ? [.isButton, .isSelected] : .isButton)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Color") {
                    ColorPicker("Color", selection: $color, supportsOpacity: false)
                }

                TimePeriodSection(schedule: $schedule, accent: color)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(entry == nil ? "New Entry" : "Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(EntryOrdering.normalizedTitle(title) == nil || schedule.recurrence == nil)
                }
            }
            // While the keyboard is open, a swipe down closes only the keyboard (via the form's
            // scroll), not the whole sheet. With the keyboard closed, the swipe closes the sheet.
            .interactiveDismissDisabled(isTitleFocused)
            .onAppear {
                // Only a new entry starts with the keyboard open.
                if entry == nil { isTitleFocused = true }
            }
        }
    }

    private func save() {
        guard let newTitle = EntryOrdering.normalizedTitle(title), let recurrence = schedule.recurrence else { return }
        let hex = HexColor.string(from: color)
        if let entry {
            entry.title = newTitle
            entry.iconName = iconName
            entry.shape = shape
            entry.colorHex = hex
            entry.recurrence = recurrence
        } else {
            modelContext.insert(ListEntry(
                title: newTitle, sortIndex: nextSortIndex, iconName: iconName,
                shape: shape, colorHex: hex, recurrence: recurrence
            ))
        }
        // Write now: autosave can lose the change if the app is closed right after.
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    EntryEditorView(entry: nil, nextSortIndex: 0)
        .modelContainer(for: ListEntry.self, inMemory: true)
}
