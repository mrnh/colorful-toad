import SwiftUI

/// A piece of styled text: used by text components and by a habit's optional text.
struct TextStyle: Codable, Hashable, Sendable {
    var text: String
    var font: WidgetFontStyle = .standard
    var textSize: Double = TextSnapshot.defaultTextSize
    /// "#RRGGBB", or empty for the system text color (black, or white in dark mode).
    var colorHex: String = ""
    var isBold = false
    var isItalic = false
    var alignment: TextAlignmentOption = .leading

    /// A habit's text starts as "Text", centered, at about a third of a grid cell's height
    /// (a cell is about 32 pt high).
    static let habitDefault = TextStyle(text: "Text", textSize: 10, alignment: .center)

    var color: Color {
        colorHex.isEmpty ? Color.primary : HexColor.color(from: colorHex)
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
            .font(style.font.font(size: style.textSize * textScale))
            .bold(style.isBold)
            .italic(style.isItalic)
            .foregroundStyle(style.color)
            .multilineTextAlignment(style.alignment.textAlignment)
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
