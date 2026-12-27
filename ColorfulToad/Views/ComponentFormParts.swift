import SwiftUI

/// Width and height in widget grid cells, each with − / + buttons.
struct SizeSteppers: View {
    @Binding var size: EntryContainerSize

    var body: some View {
        HStack(spacing: 12) {
            LabeledStepper(title: "Width", valueText: "\(size.width)") {
                Stepper("Width", value: width, in: EntryContainerSize.widthRange)
            }
            Divider()
            LabeledStepper(title: "Height", valueText: "\(size.height)") {
                Stepper("Height", value: height, in: EntryContainerSize.heightRange)
            }
        }
    }

    private var width: Binding<Int> {
        Binding { size.width } set: { size = EntryContainerSize(width: $0, height: size.height) }
    }

    private var height: Binding<Int> {
        Binding { size.height } set: { size = EntryContainerSize(width: size.width, height: $0) }
    }
}

/// Half of a row: title and value on top, the − / + buttons below.
struct LabeledStepper<Control: View>: View {
    let title: String
    let valueText: String
    @ViewBuilder var stepper: Control

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text(valueText)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            stepper
                .labelsHidden()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A component at the size it has in the widget (one grid cell ≈ 38 × 32 pt of a medium
/// widget's 306 × 126 pt content area), inside its dashed outline. Used for the pinned previews.
struct ComponentPreview<Content: View>: View {
    /// A grid cell of this iPhone's real medium widget with the standard margin. Widgets with
    /// margin "None" have larger cells; the Edit widget screen shows those at their own size.
    static var cellSize: CGSize {
        WidgetMetrics.cellSize(widgetSize: WidgetMetrics.mediumSize())
    }

    /// Taller components (up to 20 rows since 0.30.0) are shown smaller, so the pinned
    /// preview leaves room for the form.
    static var maxHeight: CGFloat { 180 }

    let size: EntryContainerSize
    @ViewBuilder var content: Content

    var body: some View {
        let natural = CGSize(width: CGFloat(size.width) * Self.cellSize.width,
                             height: CGFloat(size.height) * Self.cellSize.height)
        let scale = min(1, Self.maxHeight / max(natural.height, 1))
        content
            .frame(width: natural.width, height: natural.height)
            .scaleEffect(scale)
            .frame(width: natural.width * scale, height: natural.height * scale)
    }
}

/// Text, Style and Color sections for a `TextStyle`. Used by the text editor and by a habit's
/// "Text style" screen.
struct TextStyleSections: View {
    @Binding var style: TextStyle
    var textFooter = "Text that doesn't fit is cut off with “…”."
    /// Off for intelligent components, whose text comes from iOS (e.g. the date).
    var showsTextField = true

    var body: some View {
        if showsTextField {
            Section {
                TextField("Text", text: $style.text, axis: .vertical)
                    .lineLimit(1...5)
            } header: {
                Text("Text")
            } footer: {
                Text(textFooter)
            }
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
            Stepper(value: $style.lineSpacing, in: TextStyle.lineSpacingRange, step: 1) {
                HStack {
                    Text("Line spacing")
                    Spacer()
                    Text("\(Int(style.lineSpacing)) pt")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            Toggle("Light", isOn: $style.isLight)
                .onChange(of: style.isLight) { _, isOn in if isOn { style.isBold = false } }
            Toggle("Bold", isOn: $style.isBold)
                .onChange(of: style.isBold) { _, isOn in if isOn { style.isLight = false } }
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
            ColorWithDefault(title: "Color", hex: $style.colorHex, defaultColor: .primary)
        } header: {
            Text("Color")
        } footer: {
            Text("Default: black, or white in dark mode.")
        }
    }
}

/// A color picker plus a "Default" button. An empty `hex` means the default color, which
/// adapts to light and dark mode (for example, black or white text).
struct ColorWithDefault: View {
    let title: String
    @Binding var hex: String
    let defaultColor: Color

    var body: some View {
        HStack {
            ColorPicker(title, selection: color, supportsOpacity: false)
            Group {
                if !hex.isEmpty {
                    Button("Default") { hex = "" }
                        .buttonStyle(.borderless)
                } else {
                    Text("Default")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.leading, 16)
        }
    }

    private var color: Binding<Color> {
        Binding {
            hex.isEmpty ? defaultColor : HexColor.color(from: hex)
        } set: { newColor in
            hex = HexColor.string(from: newColor)
        }
    }
}
