import CoreGraphics
import Foundation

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
}
