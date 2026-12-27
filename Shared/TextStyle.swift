import SwiftUI

/// A piece of styled text: used by text components and by a habit's optional text.
struct TextStyle: Codable, Hashable, Sendable {
    var text: String
    var font: WidgetFontStyle = .standard
    var textSize: Double = TextSnapshot.defaultTextSize
    /// "#RRGGBB", or empty for the system text color (black, or white in dark mode).
    var colorHex: String = ""
    var isBold = false
    /// Lighter than regular. Bold wins if both are on (the editor keeps only one on).
    var isLight = false
    var isItalic = false
    var alignment: TextAlignmentOption = .leading
    /// Extra space between lines in points at widget size (0 = the font's usual spacing).
    var lineSpacing: Double = 0

    static let lineSpacingRange: ClosedRange<Double> = 0...20

    /// A habit's text starts as "Text", centered, at about a third of a grid cell's height
    /// (a cell is about 32 pt high).
    static let habitDefault = TextStyle(text: "Text", textSize: 10, alignment: .center)

    var color: Color {
        colorHex.isEmpty ? Color.primary : HexColor.color(from: colorHex)
    }
}

extension TextStyle {
    private enum CodingKeys: String, CodingKey {
        case text, font, textSize, colorHex, isBold, isLight, isItalic, alignment, lineSpacing
    }

    /// Tolerates styles saved before line spacing existed (0.31.0).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        text = try c.decode(String.self, forKey: .text)
        font = try c.decodeIfPresent(WidgetFontStyle.self, forKey: .font) ?? .standard
        textSize = try c.decodeIfPresent(Double.self, forKey: .textSize) ?? TextSnapshot.defaultTextSize
        colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? ""
        isBold = try c.decodeIfPresent(Bool.self, forKey: .isBold) ?? false
        isLight = try c.decodeIfPresent(Bool.self, forKey: .isLight) ?? false
        isItalic = try c.decodeIfPresent(Bool.self, forKey: .isItalic) ?? false
        alignment = try c.decodeIfPresent(TextAlignmentOption.self, forKey: .alignment) ?? .leading
        lineSpacing = try c.decodeIfPresent(Double.self, forKey: .lineSpacing) ?? 0
    }
}

/// The styled text on its own, cut off with "…" when it doesn't fit.
struct StyledText: View {
    let style: TextStyle
    var lineLimit: Int?
    /// Larger than 1 on widgets with margin "None", whose grid is zoomed in.
    @Environment(\.widgetTextScale) private var textScale

    var body: some View {
        Text(style.text)
            // The weight goes into the font itself, and only when Bold or Light is on, so the
            // "Bold" font style keeps its weight otherwise.
            .font(style.font.font(size: style.textSize * textScale, bold: style.isBold, light: style.isLight))
            .italic(style.isItalic)
            .foregroundStyle(style.color)
            .multilineTextAlignment(style.alignment.textAlignment)
            .lineSpacing(style.lineSpacing * textScale)
            .truncationMode(.tail)
            .lineLimit(lineLimit)
    }
}

/// Where a habit's text sits relative to its shape.
enum HabitTextPosition: String, Codable, CaseIterable, Identifiable, Sendable {
    case top, center, bottom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .top: "Top"
        case .center: "Center"
        case .bottom: "Bottom"
        }
    }
}

/// A habit's optional text and where it goes.
struct HabitLabel: Codable, Hashable, Sendable {
    var position: HabitTextPosition
    var style: TextStyle
    /// Top/bottom only: the text lies over the full-size shape instead of making room for itself.
    var coversIcon = false

    init(position: HabitTextPosition, style: TextStyle, coversIcon: Bool = false) {
        self.position = position
        self.style = style
        self.coversIcon = coversIcon
    }

    private enum CodingKeys: String, CodingKey { case position, style, coversIcon }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        position = try c.decode(HabitTextPosition.self, forKey: .position)
        style = try c.decode(TextStyle.self, forKey: .style)
        coversIcon = try c.decodeIfPresent(Bool.self, forKey: .coversIcon) ?? false
    }
}
