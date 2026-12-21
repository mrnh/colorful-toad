import CoreGraphics
import Foundation
import SwiftUI

/// The real size of a medium widget on this iPhone. The widget extension saves the size iOS
/// gives it; the app draws its previews at that size, so text is cut off in the same places
/// as on the home screen.
enum WidgetMetrics {
    /// Medium widget on a 6.1" iPhone, used until the widget has reported its size.
    static let fallbackMediumSize = CGSize(width: 338, height: 158)
    /// The usual widget content margin on iPhone ("Standard" margin).
    static let standardMargin: CGFloat = 16

    private static let widthKey = "mediumWidgetWidth"
    private static let heightKey = "mediumWidgetHeight"

    static var sharedDefaults: UserDefaults? { UserDefaults(suiteName: WidgetDesignStorage.appGroupID) }

    /// Called by the widget extension with `context.displaySize`. Ignores empty sizes.
    static func saveMediumSize(_ size: CGSize, to defaults: UserDefaults? = sharedDefaults) {
        guard size.width > 0, size.height > 0, let defaults else { return }
        defaults.set(Double(size.width), forKey: widthKey)
        defaults.set(Double(size.height), forKey: heightKey)
    }

    static func mediumSize(from defaults: UserDefaults? = sharedDefaults) -> CGSize {
        let width = defaults?.double(forKey: widthKey) ?? 0
        let height = defaults?.double(forKey: heightKey) ?? 0
        guard width > 0, height > 0 else { return fallbackMediumSize }
        return CGSize(width: width, height: height)
    }

    /// One grid cell of a widget of `size` with the given content margin.
    static func cellSize(widgetSize: CGSize, margin: CGFloat = standardMargin) -> CGSize {
        CGSize(
            width: (widgetSize.width - 2 * margin) / CGFloat(WidgetGuides.columns),
            height: (widgetSize.height - 2 * margin) / CGFloat(WidgetGuides.rows)
        )
    }

    /// Margin "None" zooms the standard grid evenly (same aspect ratio) until it reaches the
    /// first pair of widget edges, usually left and right. Everything on it, text included,
    /// grows by this factor, so it is cut off in the same places as with the standard margin.
    static func zoom(widgetSize: CGSize, standardMargins: EdgeInsets) -> CGFloat {
        let width = widgetSize.width - standardMargins.leading - standardMargins.trailing
        let height = widgetSize.height - standardMargins.top - standardMargins.bottom
        guard width > 0, height > 0 else { return 1 }
        return min(widgetSize.width / width, widgetSize.height / height)
    }

    /// The padding around the zoomed grid for margin "None": zero on the two edges it
    /// reaches, the rest split evenly on the other two.
    static func noMarginInsets(widgetSize: CGSize, standardMargins: EdgeInsets) -> EdgeInsets {
        let scale = zoom(widgetSize: widgetSize, standardMargins: standardMargins)
        let width = (widgetSize.width - standardMargins.leading - standardMargins.trailing) * scale
        let height = (widgetSize.height - standardMargins.top - standardMargins.bottom) * scale
        let horizontal = max(0, (widgetSize.width - width) / 2)
        let vertical = max(0, (widgetSize.height - height) / 2)
        return EdgeInsets(top: vertical, leading: horizontal, bottom: vertical, trailing: horizontal)
    }

    /// The same margin on all four sides.
    static func insets(_ margin: CGFloat) -> EdgeInsets {
        EdgeInsets(top: margin, leading: margin, bottom: margin, trailing: margin)
    }

    /// Padding around the grid of a widget with `margin`, at this iPhone's widget size (in the app).
    static func gridInsets(for margin: WidgetMargin, widgetSize: CGSize = mediumSize()) -> EdgeInsets {
        margin == .none
            ? noMarginInsets(widgetSize: widgetSize, standardMargins: insets(standardMargin))
            : insets(standardMargin)
    }

    /// The zoom of a widget with `margin`, at this iPhone's widget size (in the app).
    static func textScale(for margin: WidgetMargin, widgetSize: CGSize = mediumSize()) -> CGFloat {
        margin == .none ? zoom(widgetSize: widgetSize, standardMargins: insets(standardMargin)) : 1
    }
}

private struct WidgetTextScaleKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1
}

extension EnvironmentValues {
    /// Factor for all text sizes on a widget (see `WidgetMetrics.textScale`).
    var widgetTextScale: CGFloat {
        get { self[WidgetTextScaleKey.self] }
        set { self[WidgetTextScaleKey.self] = newValue }
    }
}
