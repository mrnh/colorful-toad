import SwiftUI

/// The outer look of a medium home screen widget: padding, shape, background and shadow.
struct WidgetFrame<Content: View>: View {
    /// Medium widget on a 6.1" iPhone is about 338 × 158 points.
    static var aspectRatio: CGFloat { 338 / 158 }

    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .aspectRatio(Self.aspectRatio, contentMode: .fit)
            .background(.background, in: .rect(cornerRadius: 22))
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
        WidgetFrame {
            WidgetDesignView(design: design, interaction: interaction)
                .overlay {
                    if showsGuides {
                        WidgetGuidesOverlay()
                    }
                }
        }
    }
}

/// The dashed 8 × 4 guides, as drawn in the editor.
struct WidgetGuidesOverlay: View {
    var body: some View {
        WidgetGuides()
            .stroke(Color.gray.opacity(0.6), style: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
