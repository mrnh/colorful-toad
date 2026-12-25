import CoreGraphics
import Foundation
import SwiftUI

/// The real size of a medium widget on this iPhone. The widget extension saves the size iOS
/// gives it; the app draws its previews at that size, so text is cut off in the same places
/// as on the home screen.
enum WidgetMetrics {
    /// Medium widget on a 6.1" iPhone, used until the widget has reported its size.
    static let fallbackMediumSize = CGSize(width: 338, height: 158)
    /// Small and large widgets on a 6.1" iPhone, used until they have reported their size.
    static let fallbackSmallSize = CGSize(width: 158, height: 158)
    static let fallbackLargeSize = CGSize(width: 338, height: 354)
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

    /// Whether a medium widget has reported its size yet.
    static func hasMediumSize(in defaults: UserDefaults? = sharedDefaults) -> Bool {
        (defaults?.double(forKey: widthKey) ?? 0) > 0 && (defaults?.double(forKey: heightKey) ?? 0) > 0
    }

    /// Called by the widget extension with `context.displaySize` for any size.
    static func saveSize(_ size: CGSize, for family: WidgetSize, to defaults: UserDefaults? = sharedDefaults) {
        if family == .medium { return saveMediumSize(size, to: defaults) }
        guard size.width > 0, size.height > 0, let defaults else { return }
        defaults.set(Double(size.width), forKey: "\(family.rawValue)WidgetWidth")
        defaults.set(Double(size.height), forKey: "\(family.rawValue)WidgetHeight")
    }

    /// The real size of a widget of `family` on this iPhone, or the 6.1" size until it's known.
    static func size(for family: WidgetSize, from defaults: UserDefaults? = sharedDefaults) -> CGSize {
        switch family {
        case .medium: return mediumSize(from: defaults)
        case .small, .large:
            let width = defaults?.double(forKey: "\(family.rawValue)WidgetWidth") ?? 0
            let height = defaults?.double(forKey: "\(family.rawValue)WidgetHeight") ?? 0
            if width > 0, height > 0 { return CGSize(width: width, height: height) }
            // iOS sizes: a small widget is as tall as a medium one, a large one as wide.
            let medium = mediumSize(from: defaults)
            if hasMediumSize(in: defaults) {
                return family == .small
                    ? CGSize(width: medium.height, height: medium.height)
                    : CGSize(width: medium.width, height: medium.width * fallbackLargeSize.height / fallbackLargeSize.width)
            }
            return family == .small ? fallbackSmallSize : fallbackLargeSize
        }
    }

    /// The medium widget's size when only a widget of `family` and `size` is known: a small
    /// widget is as tall as a medium one, a large one as wide (all iPhones).
    static func estimatedMediumSize(from size: CGSize, family: WidgetSize) -> CGSize {
        switch family {
        case .medium: size
        case .small: CGSize(width: size.height * fallbackMediumSize.width / fallbackMediumSize.height, height: size.height)
        case .large: CGSize(width: size.width, height: size.width * fallbackMediumSize.height / fallbackMediumSize.width)
        }
    }

    /// The grid of a `family` widget in points, with the standard margin: its cells are those
    /// of a medium widget of `medium` size with `margins`.
    static func gridSize(for family: WidgetSize, medium: CGSize, margins: EdgeInsets = insets(standardMargin)) -> CGSize {
        let cellWidth = (medium.width - margins.leading - margins.trailing) / CGFloat(WidgetGuides.columns)
        let cellHeight = (medium.height - margins.top - margins.bottom) / CGFloat(WidgetGuides.rows)
        return CGSize(width: cellWidth * CGFloat(family.columns), height: cellHeight * CGFloat(family.rows))
    }

    /// The standard margins of a widget of `widgetSize` around a centered grid of `grid` points.
    /// For a medium widget these are the usual margins; small and large ones get the space
    /// left over by whole cells as well.
    static func centeredInsets(widgetSize: CGSize, grid: CGSize) -> EdgeInsets {
        let horizontal = max(0, (widgetSize.width - grid.width) / 2)
        let vertical = max(0, (widgetSize.height - grid.height) / 2)
        return EdgeInsets(top: vertical, leading: horizontal, bottom: vertical, trailing: horizontal)
    }

    /// The standard margins of a `family` widget of `widgetSize` (home screen and app).
    static func standardInsets(
        for family: WidgetSize, widgetSize: CGSize, medium: CGSize, margins: EdgeInsets = insets(standardMargin)
    ) -> EdgeInsets {
        if family == .medium { return margins }
        return centeredInsets(widgetSize: widgetSize, grid: gridSize(for: family, medium: medium, margins: margins))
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

    /// Padding around the grid of a `family` widget with `margin`, at this iPhone's widget size
    /// (in the app) unless `widgetSize` is given.
    static func gridInsets(for margin: WidgetMargin, family: WidgetSize = .medium, widgetSize: CGSize? = nil) -> EdgeInsets {
        let (size, standard) = standardLayout(family: family, widgetSize: widgetSize)
        return margin == .none ? noMarginInsets(widgetSize: size, standardMargins: standard) : standard
    }

    /// The zoom of a `family` widget with `margin`, at this iPhone's widget size (in the app)
    /// unless `widgetSize` is given.
    static func textScale(for margin: WidgetMargin, family: WidgetSize = .medium, widgetSize: CGSize? = nil) -> CGFloat {
        guard margin == .none else { return 1 }
        let (size, standard) = standardLayout(family: family, widgetSize: widgetSize)
        return zoom(widgetSize: size, standardMargins: standard)
    }

    private static func standardLayout(family: WidgetSize, widgetSize: CGSize?) -> (CGSize, EdgeInsets) {
        let size = widgetSize ?? self.size(for: family)
        let medium = family == .medium ? size : mediumSize()
        return (size, standardInsets(for: family, widgetSize: size, medium: medium))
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
