import SwiftUI

/// The outer look of a medium home screen widget: padding, shape, background and shadow.
struct WidgetFrame<Content: View>: View {
    /// Drawn at the real size of a medium widget on this iPhone (smaller only if the screen
    /// has no room), so text is cut off exactly where the home screen cuts it off.
    static var size: CGSize { WidgetMetrics.mediumSize() }
    static var aspectRatio: CGFloat { size.width / size.height }

    var margin: WidgetMargin = .standard
    /// "#RRGGBB", or empty for the system background.
    var backgroundHex = ""
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(WidgetMetrics.gridInsets(for: margin))
            .aspectRatio(Self.aspectRatio, contentMode: .fit)
            .frame(maxWidth: Self.size.width)
            .background(WidgetBackground.style(backgroundHex), in: .rect(cornerRadius: 22))
            .clipShape(.rect(cornerRadius: 22))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }
}

/// A design drawn at the size and shape of a medium home screen widget.
struct WidgetCard: View {
    let design: WidgetDesign
    var interaction: WidgetDesignView.Interaction = .none
    /// Dashed layout guides over the content area. Only in the editor, never on the home screen.
    var showsGuides = false

    var body: some View {
        WidgetFrame(margin: design.margin, backgroundHex: design.backgroundHex) {
            WidgetDesignView(design: design, interaction: interaction)
                .environment(\.widgetTextScale, WidgetMetrics.textScale(for: design.margin))
                .overlay {
                    if showsGuides {
                        WidgetGuidesOverlay()
                    }
                }
        }
    }
}

/// The dashed 20 × 8 guides, as drawn in the editor.
struct WidgetGuidesOverlay: View {
    var body: some View {
        WidgetGuides()
            .stroke(Color.gray.opacity(0.6), style: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
