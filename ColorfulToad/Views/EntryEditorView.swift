import SwiftData
import SwiftUI
import UIKit

/// Sheet to add a new entry (`entry == nil`) or edit an existing one:
/// name, size, icon, shape, color and time period. Nothing is saved until the user taps Save.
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
    @State private var containerWidth: Int
    @State private var containerHeight: Int
    @FocusState private var focusedField: Field?

    private enum Field { case title, width, height }

    private var containerSize: EntryContainerSize {
        EntryContainerSize(width: containerWidth, height: containerHeight)
    }

    init(entry: ListEntry?, nextSortIndex: Int) {
        self.entry = entry
        self.nextSortIndex = nextSortIndex
        _title = State(initialValue: entry?.title ?? "")
        _iconName = State(initialValue: entry?.iconName ?? EntryIcons.default)
        _shape = State(initialValue: entry?.shape ?? .circle)
        _color = State(initialValue: HexColor.color(from: entry?.colorHex ?? HexColor.default))
        _schedule = State(initialValue: ScheduleDraft(entry?.recurrence ?? .default, resetMinutes: entry?.resetMinutes ?? 0))
        let size = entry?.containerSize ?? EntryContainerSize(width: 1, height: 1)
        _containerWidth = State(initialValue: size.width)
        _containerHeight = State(initialValue: size.height)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Name", text: $title)
                        .focused($focusedField, equals: .title)
                        .submitLabel(.done)
                }

                Section {
                    HStack(spacing: 16) {
                        numberField("Width", value: $containerWidth, range: EntryContainerSize.widthRange, field: .width)
                        Text("×").foregroundStyle(.secondary)
                        numberField("Height", value: $containerHeight, range: EntryContainerSize.heightRange, field: .height)
                    }
                } header: {
                    Text("Size")
                } footer: {
                    Text("In cells of the widget grid: width 1–\(EntryContainerSize.widthRange.upperBound), height 1–\(EntryContainerSize.heightRange.upperBound).")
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
            // The preview stays pinned under the title bar; the form scrolls underneath.
            .safeAreaInset(edge: .top, spacing: 0) {
                EntryContainerPreview(
                    iconName: iconName, shape: shape, color: color, size: containerSize,
                    maxSize: CGSize(width: 200, height: 72)
                )
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(.bar)
            }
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
            .interactiveDismissDisabled(focusedField != nil)
            .onAppear {
                // Only a new entry starts with the keyboard open.
                if entry == nil { focusedField = .title }
            }
        }
    }

    /// A small number box, clamped to `range` (the keyboard closes with a swipe down).
    private func numberField(_ label: String, value: Binding<Int>, range: ClosedRange<Int>, field: Field) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .foregroundStyle(.secondary)
            TextField(label, value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .frame(width: 44)
                .padding(.vertical, 6)
                .background(Color.secondary.opacity(0.12), in: .rect(cornerRadius: 8))
                .focused($focusedField, equals: field)
                .onChange(of: value.wrappedValue) { _, newValue in
                    let clamped = EntryContainerSize.clamp(newValue, to: range)
                    if clamped != newValue { value.wrappedValue = clamped }
                }
                .accessibilityLabel(label)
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
            entry.resetMinutes = schedule.resetMinutes
            entry.containerSize = containerSize
        } else {
            let newEntry = ListEntry(
                title: newTitle, sortIndex: nextSortIndex, iconName: iconName,
                shape: shape, colorHex: hex, recurrence: recurrence
            )
            newEntry.containerSize = containerSize
            newEntry.resetMinutes = schedule.resetMinutes
            modelContext.insert(newEntry)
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
