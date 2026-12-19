import SwiftUI

/// A design drawn at the size and shape of a medium home screen widget.
struct WidgetCard: View {
    let design: WidgetDesign
    var interaction: WidgetDesignView.Interaction = .none

    /// Medium widget on a 6.1" iPhone is about 338 × 158 points.
    static let aspectRatio: CGFloat = 338 / 158

    var body: some View {
        WidgetDesignView(design: design, interaction: interaction)
            .padding(16)
            .aspectRatio(Self.aspectRatio, contentMode: .fit)
            .background(.background, in: .rect(cornerRadius: 22))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }
}
