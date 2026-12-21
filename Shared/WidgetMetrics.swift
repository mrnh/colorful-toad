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

    /// How much text grows on a widget with margin "None": the grid fills the whole widget
    /// instead of the area inside the standard margins, and text zooms with it so it is cut
    /// off in the same places. Uses the width, since text is cut off at the side.
    static func textScale(widgetWidth: CGFloat, standardMargins: CGFloat) -> CGFloat {
        let standardWidth = widgetWidth - standardMargins
        guard widgetWidth > 0, standardWidth > 0 else { return 1 }
        return widgetWidth / standardWidth
    }

    /// The text zoom for a widget with `margin`, at this iPhone's widget size (in the app).
    static func textScale(for margin: WidgetMargin, widgetSize: CGSize = mediumSize()) -> CGFloat {
        margin == .none ? textScale(widgetWidth: widgetSize.width, standardMargins: 2 * standardMargin) : 1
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
