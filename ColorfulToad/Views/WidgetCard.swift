import SwiftUI

/// The outer look of a home screen widget: padding, shape, background and shadow.
struct WidgetFrame<Content: View>: View {
    /// Drawn at the real size of a widget on this iPhone (smaller only if the screen has no
    /// room), so text is cut off exactly where the home screen cuts it off.
    static var size: CGSize { WidgetMetrics.mediumSize() }

    var family: WidgetSize = .medium
    var margin: WidgetMargin = .standard
    /// "#RRGGBB", or empty for the system background.
    var backgroundHex = ""
    @ViewBuilder var content: Content

    var body: some View {
        let size = WidgetMetrics.size(for: family)
        content
            .padding(WidgetMetrics.gridInsets(for: margin, family: family))
            .aspectRatio(size.width / size.height, contentMode: .fit)
            .frame(maxWidth: size.width)
            .background(WidgetBackground.style(backgroundHex), in: .rect(cornerRadius: 22))
            .clipShape(.rect(cornerRadius: 22))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }
}

/// A design drawn at the size and shape of its home screen widget.
struct WidgetCard: View {
    let design: WidgetDesign
    var interaction: WidgetDesignView.Interaction = .none
    /// Dashed layout guides over the content area. Only in the editor, never on the home screen.
    var showsGuides = false

    var body: some View {
        WidgetFrame(family: design.size, margin: design.margin, backgroundHex: design.backgroundHex) {
            WidgetDesignView(design: design, interaction: interaction)
                .environment(\.widgetTextScale, WidgetMetrics.textScale(for: design.margin, family: design.size))
                .overlay {
                    if showsGuides {
                        WidgetGuidesOverlay(size: design.size)
                    }
                }
        }
    }
}

/// The dashed guides (20 × 8 on a medium widget), as drawn in the editor.
struct WidgetGuidesOverlay: View {
    var size: WidgetSize = .medium

    var body: some View {
        WidgetGuides(size)
            .stroke(Color.gray.opacity(0.6), style: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
