import SwiftUI

/// Size picker: a small 8 × 4 grid like the widget's. Tap the cell that should be the
/// bottom-right corner; the size runs from the top-left cell to there.
struct GridSizePicker: View {
    @Binding var size: EntryContainerSize
    var accent: Color = .accentColor

    private let columns = EntryContainerSize.widthRange.upperBound
    private let rows = EntryContainerSize.heightRange.upperBound

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Size")
                Spacer()
                Text("\(size.width) × \(size.height)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            GeometryReader { proxy in
                let cell = CGSize(width: proxy.size.width / CGFloat(columns), height: proxy.size.height / CGFloat(rows))
                ZStack(alignment: .topLeading) {
                    ForEach(0..<rows, id: \.self) { row in
                        ForEach(0..<columns, id: \.self) { column in
                            let isOn = column < size.width && row < size.height
                            RoundedRectangle(cornerRadius: 4)
                                .fill(isOn ? accent : Color.secondary.opacity(0.15))
                                .padding(2)
                                .frame(width: cell.width, height: cell.height)
                                .offset(x: CGFloat(column) * cell.width, y: CGFloat(row) * cell.height)
                        }
                    }
                }
                .contentShape(.rect)
                .onTapGesture { location in
                    let column = Int(location.x / cell.width)
                    let row = Int(location.y / cell.height)
                    size = EntryContainerSize(width: column + 1, height: row + 1)
                }
            }
            // Cells keep roughly the widget's proportions (about 38 × 32 pt).
            .aspectRatio(CGFloat(columns) * EntryContainerSize.cellAspectRatio / CGFloat(rows), contentMode: .fit)
            .accessibilityElement()
            .accessibilityLabel("Size")
            .accessibilityValue("\(size.width) by \(size.height) cells")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: size = EntryContainerSize(width: size.width + 1, height: size.height)
                case .decrement: size = EntryContainerSize(width: size.width - 1, height: size.height)
                @unknown default: break
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// A component drawn at widget scale (one cell ≈ 38 × 32 pt) inside a dashed outline,
/// scaled down to fit `maxSize`. Used for the pinned previews in the editors.
struct ComponentPreview<Content: View>: View {
    let size: EntryContainerSize
    var maxSize = CGSize(width: 300, height: 72)
    @ViewBuilder var content: Content

    var body: some View {
        let frame = EntryContainerPreview.fittedSize(aspectRatio: size.aspectRatio, in: maxSize)
        let fullSize = CGSize(width: CGFloat(size.width) * 38.25, height: CGFloat(size.height) * 31.5)
        content
            .frame(width: fullSize.width, height: fullSize.height)
            .scaleEffect(min(frame.width / fullSize.width, frame.height / fullSize.height))
            .frame(width: frame.width, height: frame.height)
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
