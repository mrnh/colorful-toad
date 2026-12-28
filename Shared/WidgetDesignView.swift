import AppIntents
import SwiftUI

extension WidgetFontStyle {
    /// With Bold or Light on, that weight; otherwise the style's own (the "Bold" style is bold).
    func font(size: Double, bold: Bool, light: Bool) -> Font {
        let base = font(size: size)
        if bold { return base.weight(.bold) }
        if light { return base.weight(.light) }
        return base
    }

    func font(size: Double) -> Font {
        switch self {
        case .standard: .system(size: size)
        case .rounded: .system(size: size, design: .rounded)
        case .serif: .system(size: size, design: .serif)
        case .monospaced: .system(size: size, design: .monospaced)
        case .bold: .system(size: size, weight: .bold)
        }
    }
}

extension WidgetDesign {
    /// Green unless the user picked another checkmark color.
    var checkmarkColor: Color {
        checkmarkHex.isEmpty ? .green : HexColor.color(from: checkmarkHex)
    }
}

extension WidgetColor {
    var color: Color {
        switch self {
        case .green: .green
        case .blue: .blue
        case .orange: .orange
        case .pink: .pink
        case .purple: .purple
        case .red: .red
        case .yellow: .yellow
        case .teal: .teal
        case .indigo: .indigo
        case .mint: .mint
        }
    }
}

/// The content of a widget (small, medium or large). Used on the home screen and for previews in the app,
/// so the list shows exactly what the widget looks like.
struct WidgetDesignView: View {
    /// How tapping a toggle is handled.
    enum Interaction {
        /// Home screen: runs an App Intent in the widget extension.
        case widgetIntent
        /// In the app: calls the closure.
        case action((WidgetToggle) -> Void)
        /// Not tappable (list previews).
        case none
    }

    let design: WidgetDesign
    var interaction: Interaction = .none
    @Environment(\.widgetComponents) private var components

    var body: some View {
        GeometryReader { proxy in
            ForEach(design.tiles) { tile in
                if let area = WidgetGridLayout.area(of: tile, in: components) {
                    let frame = WidgetGridLayout.frame(of: area, in: proxy.size, grid: design.size)
                    tileView(tile)
                        .frame(width: frame.width, height: frame.height)
                        .position(x: frame.midX, y: frame.midY)
                }
            }
        }
        .environment(\.checkmarkColor, design.checkmarkColor)
    }

    /// On the home screen, tapping a habit marks it done (or open again). Texts can't be tapped.
    @ViewBuilder
    private func tileView(_ tile: WidgetTile) -> some View {
        let tileContent = ComponentTileView(id: tile.componentID, components: components)
        if case .widgetIntent = interaction, components.habits[tile.componentID] != nil {
            Button(intent: ToggleHabitIntent(habitID: tile.componentID)) {
                tileContent
            }
            .buttonStyle(.plain)
        } else {
            tileContent
        }
    }

    /// The earlier text-and-toggles layout. Not shown at the moment; kept for later use.
    var textAndToggles: some View {
        VStack(spacing: 10) {
            Text(design.text.isEmpty ? " " : design.text)
                .font(design.font.font(size: design.clampedTextSize))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity)

            if !design.toggles.isEmpty {
                HStack(spacing: 0) {
                    ForEach(design.toggles) { toggle in
                        toggleButton(toggle)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func toggleButton(_ toggle: WidgetToggle) -> some View {
        let label = ToggleCircleLabel(toggle: toggle)
        switch interaction {
        case .widgetIntent:
            // No glass on the home screen: glassEffect hides the circles in a widget.
            Button(intent: FlipToggleIntent(designID: design.id, toggleID: toggle.id)) {
                ToggleCircleLabel(toggle: toggle, usesGlass: false)
            }
                .buttonStyle(.plain)
        case .action(let action):
            Button { action(toggle) } label: { label }
                .buttonStyle(.plain)
        case .none:
            label
        }
    }
}

/// Circle (filled = on, outlined = off) with the toggle's name in small print below.
struct ToggleCircleLabel: View {
    let toggle: WidgetToggle
    var usesGlass = true

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                if toggle.isOn {
                    Circle().fill(toggle.color.color.gradient)
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    Circle().strokeBorder(toggle.color.color, lineWidth: 3)
                }
            }
            .frame(width: 40, height: 40)
            .modifier(GlassCircle(isOn: toggle.isOn, usesGlass: usesGlass))

            Text(toggle.name)
                .font(.caption2)
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(toggle.name)
        .accessibilityValue(toggle.isOn ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
    }
}

/// Liquid Glass sheen on iOS 26 and later; plain circles on older systems.
private struct GlassCircle: ViewModifier {
    let isOn: Bool
    let usesGlass: Bool

    func body(content: Content) -> some View {
        if usesGlass, #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .circle)
        } else {
            content.shadow(color: .black.opacity(isOn ? 0.15 : 0), radius: 2, y: 1)
        }
    }
}

/// A design's background: its custom color, or the system background (white, or black in dark mode).
enum WidgetBackground {
    static func style(_ hex: String) -> AnyShapeStyle {
        hex.isEmpty ? AnyShapeStyle(.background) : AnyShapeStyle(HexColor.color(from: hex))
    }
}
