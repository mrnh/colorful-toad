import SwiftData
import SwiftUI
import UIKit

/// Sheet to add a new entry (`entry == nil`) or edit an existing one: name, size, icon, shape,
/// optional text and time period. Nothing is saved until the user taps Save.
struct EntryEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: ListEntry?
    let nextSortIndex: Int

    @State private var title: String
    @State private var size: EntryContainerSize
    @State private var iconName: String
    @State private var iconColor: Color
    @State private var iconScale: Double
    @State private var shape: EntryShape
    @State private var shapeColor: Color
    @State private var shapeScale: Double
    @State private var showsText: Bool
    @State private var textPosition: HabitTextPosition
    @State private var textStyle: TextStyle
    @State private var schedule: ScheduleDraft
    @State private var isPickingIcon = false
    @FocusState private var isTitleFocused: Bool

    init(entry: ListEntry?, nextSortIndex: Int) {
        self.entry = entry
        self.nextSortIndex = nextSortIndex
        _title = State(initialValue: entry?.title ?? "")
        _size = State(initialValue: entry?.containerSize ?? EntryContainerSize(width: 1, height: 1))
        _iconName = State(initialValue: entry?.iconName ?? EntryIcons.default)
        _iconColor = State(initialValue: HexColor.color(from: entry?.iconColorHex ?? HabitSnapshot.defaultIconColorHex))
        _iconScale = State(initialValue: entry?.iconScale ?? 1)
        _shape = State(initialValue: entry?.shape ?? .circle)
        _shapeColor = State(initialValue: HexColor.color(from: entry?.colorHex ?? HexColor.default))
        _shapeScale = State(initialValue: entry?.shapeScale ?? HabitSnapshot.defaultShapeScale)
        _showsText = State(initialValue: entry?.showsText ?? false)
        _textPosition = State(initialValue: entry?.textPosition ?? .bottom)
        _textStyle = State(initialValue: entry?.textStyle ?? .habitDefault)
        _schedule = State(initialValue: ScheduleDraft(entry?.recurrence ?? .default, resetMinutes: entry?.resetMinutes ?? 0))
    }

    /// The habit as it looks with the current settings, for the preview.
    private var draft: HabitSnapshot {
        HabitSnapshot(
            id: entry?.habitID ?? UUID(), title: title, iconName: iconName, shapeName: shape.rawValue,
            colorHex: HexColor.string(from: shapeColor), width: size.width, height: size.height,
            iconColorHex: HexColor.string(from: iconColor), shapeScale: shapeScale, iconScale: iconScale,
            label: showsText ? HabitLabel(position: textPosition, style: textStyle) : nil
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Name", text: $title)
                        .focused($isTitleFocused)
                        .submitLabel(.done)
                }

                Section {
                    SizeSteppers(size: $size)
                } header: {
                    Text("Size")
                } footer: {
                    Text("In cells of the widget grid: width 1–\(EntryContainerSize.widthRange.upperBound), height 1–\(EntryContainerSize.heightRange.upperBound).")
                }

                iconSection
                shapeSection
                textSection

                TimePeriodSection(schedule: $schedule, accent: shapeColor)
            }
            .scrollDismissesKeyboard(.interactively)
            // The preview stays pinned under the title bar; the form scrolls underneath.
            .safeAreaInset(edge: .top, spacing: 0) { preview }
            .sheet(isPresented: $isPickingIcon) {
                IconPickerSheet(selection: $iconName, accent: shapeColor)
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
            .interactiveDismissDisabled(isTitleFocused)
            .onAppear {
                // Only a new entry starts with the keyboard open.
                if entry == nil { isTitleFocused = true }
            }
        }
    }

    private var preview: some View {
        ComponentPreview(size: size) {
            HabitTileView(habit: draft, showsOutline: true)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }

    // MARK: - Sections

    private var iconSection: some View {
        Section("Icon") {
            Button {
                isPickingIcon = true
            } label: {
                HStack {
                    Text("Icon")
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: iconName)
                        .font(.title3)
                        .foregroundStyle(iconColor)
                        .frame(width: 36, height: 36)
                        .background(shapeColor, in: .rect(cornerRadius: 9))
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .accessibilityLabel("Icon")
            .accessibilityValue(iconName)
            .accessibilityHint("Opens the icon list")

            ScaleSlider(title: "Icon size", value: $iconScale, range: HabitSnapshot.iconScaleRange, defaultValue: 1)
            ColorPicker("Icon color", selection: $iconColor, supportsOpacity: false)
        }
    }

    private var shapeSection: some View {
        Section {
            HStack {
                ForEach(EntryShape.allCases) { option in
                    VStack(spacing: 6) {
                        option.shape
                            .fill(option == shape ? shapeColor : Color.secondary.opacity(0.3))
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

            ScaleSlider(title: "Shape size", value: $shapeScale, range: HabitSnapshot.shapeScaleRange,
                        defaultValue: HabitSnapshot.defaultShapeScale)
            ColorPicker("Shape color", selection: $shapeColor, supportsOpacity: false)
        } header: {
            Text("Shape")
        }
    }

    private var textSection: some View {
        Section {
            Toggle("Show text", isOn: $showsText.animation())
            if showsText {
                Picker("Position", selection: $textPosition) {
                    ForEach(HabitTextPosition.allCases) { position in
                        Text(position.displayName).tag(position)
                    }
                }
                NavigationLink {
                    HabitTextStyleScreen(style: $textStyle, preview: { preview })
                } label: {
                    HStack {
                        Text("Configure text")
                        Spacer(minLength: 12)
                        // The text as it looks, capped so it fits the row.
                        StyledText(style: rowPreviewStyle, lineLimit: 1)
                    }
                }
            }
        } header: {
            Text("Text")
        }
    }

    private var rowPreviewStyle: TextStyle {
        var style = textStyle
        style.textSize = min(style.textSize, 20)
        return style
    }

    // MARK: - Saving

    private func save() {
        guard let newTitle = EntryOrdering.normalizedTitle(title), let recurrence = schedule.recurrence else { return }
        let target = entry ?? ListEntry(title: newTitle, sortIndex: nextSortIndex)
        target.title = newTitle
        target.containerSize = size
        target.iconName = iconName
        target.iconColorHex = HexColor.string(from: iconColor)
        target.iconScale = iconScale
        target.shape = shape
        target.colorHex = HexColor.string(from: shapeColor)
        target.shapeScale = shapeScale
        target.showsText = showsText
        target.textPosition = textPosition
        target.textStyle = textStyle
        target.recurrence = recurrence
        target.resetMinutes = schedule.resetMinutes
        if entry == nil { modelContext.insert(target) }
        // Write now: autosave can lose the change if the app is closed right after.
        try? modelContext.save()
        dismiss()
    }
}

/// Overlay with all `EntryIcons`; tapping one picks it and closes the overlay.
private struct IconPickerSheet: View {
    @Binding var selection: String
    let accent: Color
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 10)], spacing: 10) {
                    ForEach(EntryIcons.all, id: \.self) { name in
                        let isOn = name == selection
                        Image(systemName: name)
                            .font(.title3)
                            .frame(width: 48, height: 48)
                            .foregroundStyle(isOn ? Color.white : Color.primary)
                            .background(isOn ? accent : Color.secondary.opacity(0.12), in: .rect(cornerRadius: 12))
                            .contentShape(.rect)
                            .onTapGesture {
                                selection = name
                                dismiss()
                            }
                            .accessibilityLabel(name)
                            .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
                    }
                }
                .padding()
            }
            .navigationTitle("Choose icon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// A habit's text and its formatting, opened from "Text style" in the habit editor.
private struct HabitTextStyleScreen<Preview: View>: View {
    @Binding var style: TextStyle
    @ViewBuilder var preview: () -> Preview

    var body: some View {
        Form {
            TextStyleSections(style: $style)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) { preview() }
        .navigationTitle("Configure text")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A percentage slider with a reset to its default.
private struct ScaleSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let defaultValue: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int((value * 100).rounded())) %")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                if abs(value - defaultValue) > 0.001 {
                    Button("Reset") { value = defaultValue }
                        .buttonStyle(.borderless)
                        .font(.subheadline)
                }
            }
            Slider(value: $value, in: range, step: 0.05)
                .accessibilityLabel(title)
                .accessibilityValue("\(Int((value * 100).rounded())) percent")
        }
    }
}

#Preview {
    EntryEditorView(entry: nil, nextSortIndex: 0)
        .modelContainer(for: ListEntry.self, inMemory: true)
}
