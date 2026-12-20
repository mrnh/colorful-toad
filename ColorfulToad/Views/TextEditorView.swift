import SwiftData
import SwiftUI
import UIKit

/// Sheet to add a new text component (`component == nil`) or edit one: name, text, size and
/// styling. Nothing is saved until the user taps Save.
struct TextEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let component: TextComponent?
    let nextSortIndex: Int

    @State private var name: String
    @State private var text: String
    @State private var width: Int
    @State private var height: Int
    @State private var font: WidgetFontStyle
    @State private var textSize: Double
    @State private var usesCustomColor: Bool
    @State private var color: Color
    @State private var isBold: Bool
    @State private var isItalic: Bool
    @State private var alignment: TextAlignmentOption
    @FocusState private var focusedField: Field?

    private enum Field { case name, text, width, height }

    init(component: TextComponent?, nextSortIndex: Int) {
        self.component = component
        self.nextSortIndex = nextSortIndex
        _name = State(initialValue: component?.name ?? "")
        _text = State(initialValue: component?.text ?? "")
        let size = component?.size ?? EntryContainerSize(width: 2, height: 1)
        _width = State(initialValue: size.width)
        _height = State(initialValue: size.height)
        _font = State(initialValue: component?.font ?? .standard)
        _textSize = State(initialValue: component?.textSize ?? TextSnapshot.defaultTextSize)
        let hex = component?.colorHex ?? ""
        _usesCustomColor = State(initialValue: !hex.isEmpty)
        _color = State(initialValue: HexColor.color(from: hex.isEmpty ? "#0A84FF" : hex))
        _isBold = State(initialValue: component?.isBold ?? false)
        _isItalic = State(initialValue: component?.isItalic ?? false)
        _alignment = State(initialValue: component?.alignment ?? .leading)
    }

    private var size: EntryContainerSize { EntryContainerSize(width: width, height: height) }

    private var snapshot: TextSnapshot {
        TextSnapshot(
            id: component?.componentID ?? UUID(), name: name,
            text: text.isEmpty ? "Text" : text,
            width: size.width, height: size.height, font: font, textSize: textSize,
            colorHex: usesCustomColor ? HexColor.string(from: color) : "",
            isBold: isBold, isItalic: isItalic, alignment: alignment
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .focused($focusedField, equals: .name)
                        .submitLabel(.done)
                } header: {
                    Text("Name")
                } footer: {
                    Text("Only shown in the app's lists.")
                }

                Section {
                    TextField("Text", text: $text, axis: .vertical)
                        .lineLimit(1...5)
                        .focused($focusedField, equals: .text)
                } header: {
                    Text("Text")
                } footer: {
                    Text("Shown in the widget. Text that doesn't fit is cut off with “…”.")
                }

                Section {
                    HStack(spacing: 16) {
                        numberField("Width", value: $width, range: EntryContainerSize.widthRange, field: .width)
                        Text("×").foregroundStyle(.secondary)
                        numberField("Height", value: $height, range: EntryContainerSize.heightRange, field: .height)
                    }
                } header: {
                    Text("Size")
                } footer: {
                    Text("In cells of the widget grid: width 1–\(EntryContainerSize.widthRange.upperBound), height 1–\(EntryContainerSize.heightRange.upperBound).")
                }

                Section("Style") {
                    FontStyleDropdown(selection: $font)
                    Stepper(value: $textSize, in: TextSnapshot.textSizeRange, step: 1) {
                        HStack {
                            Text("Text size")
                            Spacer()
                            Text("\(Int(textSize)) pt")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    Toggle("Bold", isOn: $isBold)
                    Toggle("Italic", isOn: $isItalic)
                    Picker("Alignment", selection: $alignment) {
                        ForEach(TextAlignmentOption.allCases) { option in
                            Label(option.displayName, systemImage: option.systemImage)
                                .labelStyle(.iconOnly)
                                .tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Alignment")
                }

                Section {
                    Toggle("Custom color", isOn: $usesCustomColor)
                    if usesCustomColor {
                        ColorPicker("Color", selection: $color, supportsOpacity: false)
                    }
                } header: {
                    Text("Color")
                } footer: {
                    Text("Without a custom color, the text is black, or white in dark mode.")
                }
            }
            .scrollDismissesKeyboard(.interactively)
            // The preview stays pinned under the title bar; the form scrolls underneath.
            .safeAreaInset(edge: .top, spacing: 0) {
                let frame = EntryContainerPreview.fittedSize(
                    aspectRatio: size.aspectRatio, in: CGSize(width: 300, height: 72)
                )
                // Drawn at widget scale (one cell ≈ 38 × 32 pt), then scaled down to fit.
                let fullSize = CGSize(width: CGFloat(size.width) * 38.25, height: CGFloat(size.height) * 31.5)
                TextTileView(text: snapshot, showsOutline: true)
                    .frame(width: fullSize.width, height: fullSize.height)
                    .scaleEffect(min(1, frame.width / fullSize.width))
                    .frame(width: frame.width, height: frame.height)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(.bar)
            }
            .navigationTitle(component == nil ? "New Text" : "Edit Text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(EntryOrdering.normalizedTitle(name) == nil)
                }
            }
            .interactiveDismissDisabled(focusedField != nil)
            .onAppear {
                if component == nil { focusedField = .name }
            }
        }
    }

    /// A small number box, clamped to `range`.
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
        guard let newName = EntryOrdering.normalizedTitle(name) else { return }
        let target = component ?? TextComponent(name: newName, text: text, sortIndex: nextSortIndex)
        target.name = newName
        target.text = text
        target.size = size
        target.font = font
        target.textSize = textSize
        target.colorHex = usesCustomColor ? HexColor.string(from: color) : ""
        target.isBold = isBold
        target.isItalic = isItalic
        target.alignment = alignment
        if component == nil { modelContext.insert(target) }
        // Write now: autosave can lose the change if the app is closed right after.
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    TextEditorView(component: nil, nextSortIndex: 0)
        .modelContainer(for: TextComponent.self, inMemory: true)
}
