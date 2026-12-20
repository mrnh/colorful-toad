import SwiftUI

/// Width and height in widget grid cells, each with − / + buttons.
struct SizeSteppers: View {
    @Binding var size: EntryContainerSize

    var body: some View {
        Stepper(value: width, in: EntryContainerSize.widthRange) {
            row("Width", value: size.width)
        }
        Stepper(value: height, in: EntryContainerSize.heightRange) {
            row("Height", value: size.height)
        }
    }

    private func row(_ title: String, value: Int) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("\(value)")
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }

    private var width: Binding<Int> {
        Binding { size.width } set: { size = EntryContainerSize(width: $0, height: size.height) }
    }

    private var height: Binding<Int> {
        Binding { size.height } set: { size = EntryContainerSize(width: size.width, height: $0) }
    }
}

/// A component at the size it has in the widget (one grid cell ≈ 38 × 32 pt of a medium
/// widget's 306 × 126 pt content area), inside its dashed outline. Used for the pinned previews.
struct ComponentPreview<Content: View>: View {
    static var cellSize: CGSize {
        CGSize(width: 306 / CGFloat(WidgetGuides.columns), height: 126 / CGFloat(WidgetGuides.rows))
    }

    let size: EntryContainerSize
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(width: CGFloat(size.width) * Self.cellSize.width,
                   height: CGFloat(size.height) * Self.cellSize.height)
    }
}

/// Text, Style and Color sections for a `TextStyle`. Used by the text editor and by a habit's
/// "Text style" screen.
struct TextStyleSections: View {
    @Binding var style: TextStyle
    var textFooter = "Text that doesn't fit is cut off with “…”."

    var body: some View {
        Section {
            TextField("Text", text: $style.text, axis: .vertical)
                .lineLimit(1...5)
        } header: {
            Text("Text")
        } footer: {
            Text(textFooter)
        }

        Section("Style") {
            FontStyleDropdown(selection: $style.font)
            Stepper(value: $style.textSize, in: TextSnapshot.textSizeRange, step: 1) {
                HStack {
                    Text("Text size")
                    Spacer()
                    Text("\(Int(style.textSize)) pt")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            Toggle("Bold", isOn: $style.isBold)
            Toggle("Italic", isOn: $style.isItalic)
            Picker("Alignment", selection: $style.alignment) {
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
            Toggle("Custom color", isOn: usesCustomColor)
            if !style.colorHex.isEmpty {
                ColorPicker("Color", selection: color, supportsOpacity: false)
            }
        } header: {
            Text("Color")
        } footer: {
            Text("Without a custom color, the text is black, or white in dark mode.")
        }
    }

    private var usesCustomColor: Binding<Bool> {
        Binding {
            !style.colorHex.isEmpty
        } set: { isOn in
            style.colorHex = isOn ? "#0A84FF" : ""
        }
    }

    private var color: Binding<Color> {
        Binding {
            HexColor.color(from: style.colorHex)
        } set: { newColor in
            style.colorHex = HexColor.string(from: newColor)
        }
    }
}
