import SwiftUI

/// Outline of the content area with the grid lines: 20 columns × 8 rows on a medium widget,
/// 8 × 8 on a small one, 20 × 20 on a large one.
struct WidgetGuides: Shape {
    /// The medium widget's grid. Cell sizes everywhere are based on it.
    static let rows = 8
    /// 16 in 0.23.x; four columns were added on the right in 0.24.0 (cells got narrower,
    /// positions and sizes stayed the same).
    static let columns = 20
    /// The most cells any widget size has (large), the limit for component sizes.
    static let maxColumns = 20
    static let maxRows = 20
    /// 1 = the 8 × 4 grid before 0.23.0, 2 = the finer grid since. Data saved with version 1 has all
    /// positions and sizes doubled when it is read (see `GridMigration`).
    static let gridVersion = 2

    var columns: Int
    var rows: Int

    init(_ size: WidgetSize = .medium) {
        columns = size.columns
        rows = size.rows
    }

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        for row in 1..<rows {
            let y = rect.minY + rect.height * CGFloat(row) / CGFloat(rows)
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        for column in 1..<columns {
            let x = rect.minX + rect.width * CGFloat(column) / CGFloat(columns)
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        return path
    }
}

/// Placement rules for tiles on a widget's grid (`WidgetSize`, medium unless given).
/// Pure logic, shared by the editor and the tests.
struct WidgetGridLayout {
    static let columns = WidgetGuides.columns
    static let rows = WidgetGuides.rows

    /// A rectangle of cells.
    struct Area: Equatable {
        var column: Int
        var row: Int
        var width: Int
        var height: Int

        /// Inside the medium grid.
        var fitsInGrid: Bool { fits(in: .medium) }

        func fits(in grid: WidgetSize) -> Bool {
            column >= 0 && row >= 0 && width >= 1 && height >= 1
                && column + width <= grid.columns
                && row + height <= grid.rows
        }

        func overlaps(_ other: Area) -> Bool {
            column < other.column + other.width && other.column < column + width
                && row < other.row + other.height && other.row < row + height
        }
    }

    /// The cell under `point` in a content area of `size`, clamped to the grid.
    static func cell(at point: CGPoint, in size: CGSize, grid: WidgetSize = .medium) -> (column: Int, row: Int) {
        guard size.width > 0, size.height > 0 else { return (0, 0) }
        let column = Int(point.x / (size.width / CGFloat(grid.columns)))
        let row = Int(point.y / (size.height / CGFloat(grid.rows)))
        return (min(max(column, 0), grid.columns - 1), min(max(row, 0), grid.rows - 1))
    }

    /// The frame of `area` in a content area of `size`.
    static func frame(of area: Area, in size: CGSize, grid: WidgetSize = .medium) -> CGRect {
        let cellWidth = size.width / CGFloat(grid.columns)
        let cellHeight = size.height / CGFloat(grid.rows)
        return CGRect(
            x: CGFloat(area.column) * cellWidth, y: CGFloat(area.row) * cellHeight,
            width: CGFloat(area.width) * cellWidth, height: CGFloat(area.height) * cellHeight
        )
    }

    /// The cells `tile` covers, or `nil` if its component was deleted.
    static func area(of tile: WidgetTile, in components: WidgetComponents) -> Area? {
        guard let size = components.size(of: tile.componentID) else { return nil }
        return Area(column: tile.column, row: tile.row, width: size.width, height: size.height)
    }

    /// Areas of the tiles whose component still exists (deleted ones take no space).
    static func areas(of tiles: [WidgetTile], components: WidgetComponents, ignoring ignoredTile: UUID? = nil) -> [Area] {
        tiles.compactMap { tile in
            tile.id == ignoredTile ? nil : area(of: tile, in: components)
        }
    }

    /// Tiles that no longer fit, usually because their component grew after it was placed:
    /// they stick out of the grid. Overlapping is fine since 0.39.0: later tiles lie on top.
    static func misplacedTiles(in tiles: [WidgetTile], components: WidgetComponents, grid: WidgetSize = .medium) -> Set<UUID> {
        Set(tiles.compactMap { tile in
            guard let area = area(of: tile, in: components), !area.fits(in: grid) else { return nil }
            return tile.id
        })
    }

    /// The tiles after `id` was dropped somewhere: it moves to the end, so it lies on top.
    static func movingToTop(_ id: UUID, in tiles: [WidgetTile], column: Int, row: Int) -> [WidgetTile] {
        guard let index = tiles.firstIndex(where: { $0.id == id }) else { return tiles }
        var result = tiles
        var tile = result.remove(at: index)
        tile.column = column
        tile.row = row
        result.append(tile)
        return result
    }

    /// Whether `area` lies fully inside the grid and doesn't overlap any of `occupied`.
    static func canPlace(_ area: Area, avoiding occupied: [Area], grid: WidgetSize = .medium) -> Bool {
        area.fits(in: grid) && !occupied.contains { $0.overlaps(area) }
    }
}

/// One placed habit, drawn like the preview in Edit Entry: the badge in its container, with the
/// optional text above, below or on top. Anything larger than the container is cut off.
struct HabitTileView: View {
    let habit: HabitSnapshot
    /// Dashed container outline (editor only).
    var showsOutline = false
    var isDone = false

    var body: some View {
        GeometryReader { proxy in
            // One grid cell of this tile, for stretched shapes measured in cells.
            let cell = CGSize(width: proxy.size.width / CGFloat(max(habit.width, 1)),
                              height: proxy.size.height / CGFloat(max(habit.height, 1)))
            content(cell: cell, tile: proxy.size)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .clipped()
        .tileBorder(habit.showsBorder)
        .overlay {
            if showsOutline {
                Rectangle()
                    .stroke(Color.gray.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(habit.title)
        .accessibilityValue(isDone ? "Done" : "Open")
    }

    @ViewBuilder
    private func content(cell: CGSize, tile: CGSize) -> some View {
        switch habit.label {
        case let label? where label.coversIcon && label.position != .center:
            // Text over the full-size shape, at the top or bottom edge.
            ZStack(alignment: label.position == .top ? .top : .bottom) {
                badgeArea(cell: cell, tile: tile)
                labelText(label.style, lineLimit: 2)
            }
        case let label? where label.position == .top:
            VStack(spacing: 2) {
                labelText(label.style, lineLimit: 2)
                badgeArea(cell: cell, tile: tile)
            }
        case let label? where label.position == .bottom:
            VStack(spacing: 2) {
                badgeArea(cell: cell, tile: tile)
                labelText(label.style, lineLimit: 2)
            }
        case let label?:
            ZStack {
                badgeArea(cell: cell, tile: tile)
                labelText(label.style, lineLimit: nil)
                    .frame(maxHeight: .infinity)
            }
        case nil:
            badgeArea(cell: cell, tile: tile)
        }
    }

    /// The badge, centered in the space it gets.
    private func badgeArea(cell: CGSize, tile: CGSize) -> some View {
        GeometryReader { proxy in
            let side = max(min(proxy.size.width, proxy.size.height) * habit.shapeScale, 0)
            let stretched = stretchedSize(cell: cell, tile: tile)
            let badge = habit.shape.isStretchable ? (stretched ?? CGSize(width: side, height: side)) : CGSize(width: side, height: side)
            EntryBadge(
                iconName: habit.iconName, shape: habit.shape, color: HexColor.color(from: habit.colorHex),
                size: side, isDone: isDone,
                iconColor: HexColor.color(from: habit.iconColorHex), iconScale: habit.iconScale,
                stretchedSize: stretched,
                cornerRadius: habit.cornerRadius, showsCheckmark: false
            )
            .frame(width: proxy.size.width, height: proxy.size.height)
            .overlay(alignment: .topLeading) {
                if isDone {
                    let check = Self.checkmarkPlacement(badge: badge, area: proxy.size)
                    DoneCheckmark(size: check.size)
                        .position(check.center)
                }
            }
        }
    }

    /// The checkmark at the badge's top-right corner, moved inward where it would stick out of
    /// the tile (large shapes, small cells), so it is always shown completely.
    static func checkmarkPlacement(badge: CGSize, area: CGSize) -> (size: CGFloat, center: CGPoint) {
        let size = max(min(badge.width, badge.height, area.width, area.height) / 3, 0)
        let half = size / 2
        // Badge is centered in the area; its corner, with the checkmark slightly outside.
        let cornerX = (area.width + badge.width) / 2
        let cornerY = (area.height - badge.height) / 2
        // Up to 1 pt for the white ring around the checkmark.
        let inset = half + max(1, size * 0.04)
        let x = min(max(cornerX - size * 0.32, inset), area.width - inset)
        let y = min(max(cornerY + size * 0.32, inset), area.height - inset)
        return (size, CGPoint(x: x, y: y))
    }

    /// Circles and rectangles are always drawn from their size in units (see `ShapeSizing`).
    private func stretchedSize(cell: CGSize, tile: CGSize) -> CGSize? {
        guard habit.shape.isStretchable else { return nil }
        let units = ShapeSizing.units(for: habit, container: tile, cell: cell)
        let unit = Double(ShapeSizing.unit(cell: cell))
        return CGSize(width: units.width * unit, height: units.height * unit)
    }

    private func labelText(_ style: TextStyle, lineLimit: Int?) -> some View {
        StyledText(style: style, lineLimit: lineLimit)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity, alignment: style.alignment.frameAlignment)
            .fixedSize(horizontal: false, vertical: lineLimit != nil)
            .opacity(isDone ? 0.5 : 1)
    }
}

/// Converts data from the 8 × 4 grid (before 0.23.0) to the 16 × 8 grid: every position and
/// size doubles, so everything stays where it was and keeps its size on screen.
enum GridMigration {
    static let factor = 2

    static func needsMigration(_ version: Int?) -> Bool { (version ?? 1) < WidgetGuides.gridVersion }

    static func tile(_ tile: WidgetTile) -> WidgetTile {
        var tile = tile
        tile.column *= factor
        tile.row *= factor
        return tile
    }

    static func size(_ value: Int) -> Int { value * factor }
    static func shapeUnits(_ value: Double) -> Double { value * Double(factor) }
}

/// The optional border around a component's tile (off by default): a thin line in the
/// system text color, just inside the tile's cells.
struct TileBorder: ViewModifier {
    let isShown: Bool
    @Environment(\.widgetTextScale) private var scale

    func body(content: Content) -> some View {
        content.overlay {
            if isShown {
                RoundedRectangle(cornerRadius: 4 * scale)
                    .strokeBorder(Color.primary.opacity(0.35), lineWidth: max(1, scale))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

extension View {
    func tileBorder(_ isShown: Bool) -> some View {
        modifier(TileBorder(isShown: isShown))
    }
}
