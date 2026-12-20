import SwiftUI

/// A design drawn at the size and shape of a medium home screen widget.
struct WidgetCard: View {
    let design: WidgetDesign
    var interaction: WidgetDesignView.Interaction = .none
    /// Dashed layout guides over the content area. Only in the editor, never on the home screen.
    var showsGuides = false

    /// Medium widget on a 6.1" iPhone is about 338 × 158 points.
    static let aspectRatio: CGFloat = 338 / 158

    var body: some View {
        WidgetDesignView(design: design, interaction: interaction)
            .overlay {
                if showsGuides {
                    WidgetGuides()
                        .stroke(Color.gray.opacity(0.6), style: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .padding(16)
            .aspectRatio(Self.aspectRatio, contentMode: .fit)
            .background(.background, in: .rect(cornerRadius: 22))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }
}

/// Outline of the content area, 3 horizontal lines (quarters) and 7 vertical lines (eighths).
struct WidgetGuides: Shape {
    static let rows = 4
    static let columns = 8

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        for row in 1..<Self.rows {
            let y = rect.minY + rect.height * CGFloat(row) / CGFloat(Self.rows)
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        for column in 1..<Self.columns {
            let x = rect.minX + rect.width * CGFloat(column) / CGFloat(Self.columns)
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        return path
    }
}
