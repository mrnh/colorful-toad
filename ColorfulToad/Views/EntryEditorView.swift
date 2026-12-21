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
    /// Stretched circle/rectangle in grid cells; 0 = square.
    @State private var shapeWidth: Double
    @State private var shapeHeight: Double
    @State private var isPickingMoreShapes = false
    @State private var cornerRadius: Double
    @State private var textCoversIcon: Bool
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
        _shapeWidth = State(initialValue: entry?.shapeWidth ?? 0)
        _shapeHeight = State(initialValue: entry?.shapeHeight ?? 0)
        _cornerRadius = State(initialValue: entry?.cornerRadius ?? HabitSnapshot.defaultCornerRadius)
        _textCoversIcon = State(initialValue: entry?.textCoversIcon ?? false)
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
            label: showsText ? HabitLabel(position: textPosition, style: textStyle, coversIcon: textCoversIcon) : nil,
            shapeWidth: shapeWidth, shapeHeight: shapeHeight, cornerRadius: cornerRadius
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
            .sheet(isPresented: $isPickingMoreShapes) {
                MoreShapesSheet(selection: $shape, color: shapeColor)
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
                        .foregroundStyle(.primary)
                        .frame(width: 36, height: 36)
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
        Section("Shape") {
            HStack {
                ForEach(EntryShape.primary) { option in
                    shapeOption(option, isSelected: option == shape) { shape = option }
                }
                // "More" shows the chosen triangle/pentagon/hexagon, if any.
                let moreShape = EntryShape.more.contains(shape) ? shape : nil
                Button {
                    isPickingMoreShapes = true
                } label: {
                    VStack(spacing: 6) {
                        Group {
                            if let moreShape {
                                moreShape.shape.fill(shapeColor)
                            } else {
                                Image(systemName: "ellipsis")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 36, height: 36)
                        Text(moreShape?.displayName ?? "More")
                            .font(.caption2)
                            .foregroundStyle(moreShape != nil ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("More shapes")
                .accessibilityValue(moreShape?.displayName ?? "")
            }
            .padding(.vertical, 4)

            if shape.isStretchable {
                HStack(spacing: 16) {
                    HalfCellStepper(title: "Width", value: stretchedWidth, maximum: maximumShapeWidth)
                    Divider()
                    HalfCellStepper(title: "Height", value: stretchedHeight, maximum: maximumShapeHeight)
                }
                if shapeWidth > 0 {
                    Button("Back to \(shape == .circle ? "circle" : "square")") {
                        shapeWidth = 0
                        shapeHeight = 0
                    }
                }
            } else {
                ScaleSlider(title: "Shape size", value: $shapeScale, range: HabitSnapshot.shapeScaleRange,
                            defaultValue: HabitSnapshot.defaultShapeScale)
            }
            if shape.hasCorners {
                PointSlider(title: "Edge radius", value: $cornerRadius, range: HabitSnapshot.cornerRadiusRange,
                            defaultValue: HabitSnapshot.defaultCornerRadius)
            }
            ColorPicker("Shape color", selection: $shapeColor, supportsOpacity: false)
        }
    }

    private func shapeOption(_ option: EntryShape, isSelected: Bool, select: @escaping () -> Void) -> some View {
        VStack(spacing: 6) {
            (option == .square ? AnyShape(Rectangle()) : option.shape)
                .fill(isSelected ? shapeColor : Color.secondary.opacity(0.3))
                .frame(width: option == .square ? 30 : 36, height: option == .square ? 30 : 36)
                .frame(width: 36, height: 36)
            Text(option.displayName)
                .font(.caption2)
                .foregroundStyle(isSelected ? .primary : .secondary)
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .onTapGesture(perform: select)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(option.displayName)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var previewCell: CGSize { ComponentPreview<EmptyView>.cellSize }

    private var previewContainer: CGSize {
        CGSize(width: CGFloat(size.width) * previewCell.width, height: CGFloat(size.height) * previewCell.height)
    }

    /// The unstretched shape's size in units (see `ShapeSizing`), the steppers' starting point.
    private var automaticShapeSize: (width: Double, height: Double) {
        let side = ShapeSizing.automaticUnits(shape: shape, shapeScale: shapeScale,
                                              container: previewContainer, cell: previewCell)
        return (side, side)
    }

    private var maximumShapeWidth: Double { ShapeSizing.maximumUnits(points: previewContainer.width, cell: previewCell) }
    private var maximumShapeHeight: Double { ShapeSizing.maximumUnits(points: previewContainer.height, cell: previewCell) }

    /// Moving one slider fixes both values, starting from the square's current size.
    private var stretchedWidth: Binding<Double> {
        Binding {
            shapeWidth > 0 ? shapeWidth : automaticShapeSize.width
        } set: { newValue in
            if shapeHeight <= 0 { shapeHeight = automaticShapeSize.height }
            shapeWidth = newValue
        }
    }

    private var stretchedHeight: Binding<Double> {
        Binding {
            shapeHeight > 0 ? shapeHeight : automaticShapeSize.height
        } set: { newValue in
            if shapeWidth <= 0 { shapeWidth = automaticShapeSize.width }
            shapeHeight = newValue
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
                if textPosition != .center {
                    Toggle("Text covers icon", isOn: $textCoversIcon)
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
        target.shapeWidth = shape.isStretchable ? min(shapeWidth, maximumShapeWidth) : 0
        target.shapeHeight = shape.isStretchable ? min(shapeHeight, maximumShapeHeight) : 0
        target.cornerRadius = cornerRadius
        target.textCoversIcon = textCoversIcon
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
    @State private var query = ""

    private var icons: [String] { EntryIcons.matching(query) }

    var body: some View {
        NavigationStack {
            ScrollView {
                if icons.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 10)], spacing: 10) {
                    ForEach(icons, id: \.self) { name in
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
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search icons")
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

/// Title and value with − / + below, in half grid cells (0.5 … `maximum`), for half a row.
private struct HalfCellStepper: View {
    let title: String
    @Binding var value: Double
    let maximum: Double

    var body: some View {
        LabeledStepper(title: title, valueText: value.formatted(.number.precision(.fractionLength(0...1)))) {
            Stepper(title, value: clamped, in: 0.5...max(maximum, 0.5), step: 0.5)
        }
    }

    private var clamped: Binding<Double> {
        Binding { min(max(value, 0.5), max(maximum, 0.5)) } set: { value = $0 }
    }
}

/// Triangle, pentagon and hexagon, opened from "More" in the Shape section.
private struct MoreShapesSheet: View {
    @Binding var selection: EntryShape
    let color: Color
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            HStack(spacing: 24) {
                ForEach(EntryShape.more) { option in
                    let isOn = option == selection
                    VStack(spacing: 8) {
                        option.shape
                            .fill(isOn ? color : Color.secondary.opacity(0.3))
                            .frame(width: 56, height: 56)
                        Text(option.displayName)
                            .font(.subheadline)
                            .foregroundStyle(isOn ? .primary : .secondary)
                    }
                    .contentShape(.rect)
                    .onTapGesture {
                        selection = option
                        dismiss()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(option.displayName)
                    .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .navigationTitle("More shapes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.height(220)])
    }
}

/// A slider in whole points with a reset to its default.
private struct PointSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let defaultValue: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.rounded())) pt")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                if abs(value - defaultValue) > 0.001 {
                    Button("Reset") { value = defaultValue }
                        .buttonStyle(.borderless)
                        .font(.subheadline)
                }
            }
            Slider(value: $value, in: range, step: 1)
                .accessibilityLabel(title)
                .accessibilityValue("\(Int(value.rounded())) points")
        }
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
