import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import ColorfulToad

/// Small (8 × 8) and large (20 × 20) widgets with the medium widget's cells (0.30.0).
struct WidgetSizeTests {
    /// Widget sizes in points from Apple's Human Interface Guidelines: (small, medium, large).
    let iPhones: [(CGSize, CGSize, CGSize)] = [
        (CGSize(width: 170, height: 170), CGSize(width: 364, height: 170), CGSize(width: 364, height: 382)),
        (CGSize(width: 158, height: 158), CGSize(width: 338, height: 158), CGSize(width: 338, height: 354)),
        (CGSize(width: 155, height: 155), CGSize(width: 329, height: 155), CGSize(width: 329, height: 345)),
        (CGSize(width: 148, height: 148), CGSize(width: 321, height: 148), CGSize(width: 321, height: 324)),
        (CGSize(width: 141, height: 141), CGSize(width: 292, height: 141), CGSize(width: 292, height: 311)),
    ]

    @Test func gridsPerSize() {
        #expect(WidgetSize.small.columns == 8 && WidgetSize.small.rows == 8)
        #expect(WidgetSize.medium.columns == 20 && WidgetSize.medium.rows == 8)
        #expect(WidgetSize.large.columns == 20 && WidgetSize.large.rows == 20)
        #expect(WidgetSize.allCases.map(\.iconGrid) == ["2x2", "4x2", "4x4"])
    }

    @Test func gridsFitOnEveryIPhone() {
        for (small, medium, large) in iPhones {
            let margins = WidgetMetrics.insets(16)
            let smallGrid = WidgetMetrics.gridSize(for: .small, medium: medium, margins: margins)
            let largeGrid = WidgetMetrics.gridSize(for: .large, medium: medium, margins: margins)
            // Inside the widget, never more than the standard margin plus about one cell.
            #expect(smallGrid.width <= small.width - 31.9 && smallGrid.height <= small.height - 31.9, "\(small)")
            #expect(largeGrid.width <= large.width - 31.9 && largeGrid.height <= large.height - 31.9, "\(large)")
            let cellHeight = (medium.height - 32) / 8
            #expect(small.height - 32 - smallGrid.height < cellHeight)
            #expect(large.height - 32 - largeGrid.height < cellHeight)
        }
    }

    @Test func mediumKeepsItsMargins() {
        let medium = CGSize(width: 338, height: 158)
        #expect(WidgetMetrics.standardInsets(for: .medium, widgetSize: medium, medium: medium) == WidgetMetrics.insets(16))
        #expect(WidgetMetrics.gridSize(for: .medium, medium: medium) == CGSize(width: 306, height: 126))
    }

    @Test func smallGridIsCentered() {
        let medium = CGSize(width: 338, height: 158)
        let small = CGSize(width: 158, height: 158)
        let insets = WidgetMetrics.standardInsets(for: .small, widgetSize: small, medium: medium)
        let grid = WidgetMetrics.gridSize(for: .small, medium: medium)
        #expect(abs(grid.width - 306.0 / 20 * 8) < 0.0001)
        #expect(abs(insets.leading - insets.trailing) < 0.0001)
        #expect(abs(insets.leading + insets.trailing + grid.width - small.width) < 0.0001)
        #expect(abs(insets.top - 16) < 0.0001) // 8 rows fill the height exactly
    }

    @Test func estimatedMediumFromOtherSizes() {
        let fromSmall = WidgetMetrics.estimatedMediumSize(from: CGSize(width: 158, height: 158), family: .small)
        #expect(abs(fromSmall.width - 338) < 0.0001 && fromSmall.height == 158)
        let fromLarge = WidgetMetrics.estimatedMediumSize(from: CGSize(width: 338, height: 354), family: .large)
        #expect(fromLarge.width == 338 && abs(fromLarge.height - 158) < 0.0001)
    }

    @Test func savesSizesPerFamily() {
        let defaults = UserDefaults(suiteName: "WidgetSizeTests-\(UUID().uuidString)")!
        #expect(WidgetMetrics.size(for: .small, from: defaults) == WidgetMetrics.fallbackSmallSize)
        #expect(WidgetMetrics.size(for: .large, from: defaults) == WidgetMetrics.fallbackLargeSize)
        WidgetMetrics.saveSize(CGSize(width: 364, height: 170), for: .medium, to: defaults)
        // Known medium size: small is as tall, large as wide.
        #expect(WidgetMetrics.size(for: .small, from: defaults) == CGSize(width: 170, height: 170))
        #expect(WidgetMetrics.size(for: .large, from: defaults).width == 364)
        WidgetMetrics.saveSize(CGSize(width: 171, height: 171), for: .small, to: defaults)
        #expect(WidgetMetrics.size(for: .small, from: defaults) == CGSize(width: 171, height: 171))
        #expect(WidgetMetrics.mediumSize(from: defaults) == CGSize(width: 364, height: 170))
    }

    @Test func placementUsesTheDesignsGrid() {
        let wide = WidgetGridLayout.Area(column: 0, row: 0, width: 12, height: 4)
        #expect(WidgetGridLayout.canPlace(wide, avoiding: [], grid: .medium))
        #expect(!WidgetGridLayout.canPlace(wide, avoiding: [], grid: .small))
        let tall = WidgetGridLayout.Area(column: 0, row: 4, width: 4, height: 16)
        #expect(WidgetGridLayout.canPlace(tall, avoiding: [], grid: .large))
        #expect(!WidgetGridLayout.canPlace(tall, avoiding: [], grid: .medium))
        let corner = WidgetGridLayout.cell(at: CGPoint(x: 999, y: 999), in: CGSize(width: 100, height: 100), grid: .small)
        #expect(corner.column == 7 && corner.row == 7)
        #expect(WidgetSize.small.fits(width: 8, height: 8) && !WidgetSize.small.fits(width: 9, height: 2))
    }

    @Test func designsKeepTheirSizeAndOldOnesAreMedium() throws {
        let design = WidgetDesign(name: "S", text: "", size: .small)
        let decoded = try JSONDecoder().decode(WidgetDesign.self, from: JSONEncoder().encode(design))
        #expect(decoded.size == .small)
        #expect(design.duplicated(existingNames: []).size == .small)
        let old = #"{"id":"\#(UUID().uuidString)","name":"Old","gridVersion":2}"#
        #expect(try JSONDecoder().decode(WidgetDesign.self, from: Data(old.utf8)).size == .medium)
    }

    @Test func componentsCanBeTwentyRowsHigh() {
        #expect(EntryContainerSize(width: 4, height: 25).height == 20)
        #expect(EntryContainerSize.heightRange == 1...20)
    }

    @Test func pickerShowsTheSize() {
        let entity = WidgetDesignEntity(WidgetDesign(name: "Morning", text: "", size: .large))
        #expect(entity.size == .large)
        #expect(entity.name == "Morning")
    }
}

/// 0.35.0: the done checkmark's color per widget, green by default.
struct CheckmarkColorTests {
    @Test func greenByDefaultAndForOldDesigns() throws {
        #expect(WidgetDesign(name: "W", text: "").checkmarkHex.isEmpty)
        let old = #"{"id":"\#(UUID().uuidString)","name":"Old","gridVersion":2}"#
        #expect(try JSONDecoder().decode(WidgetDesign.self, from: Data(old.utf8)).checkmarkHex.isEmpty)
    }

    @Test func colorIsSavedAndDuplicated() throws {
        var design = WidgetDesign(name: "W", text: "")
        design.checkmarkHex = "#FF9500"
        #expect(try JSONDecoder().decode(WidgetDesign.self, from: JSONEncoder().encode(design)).checkmarkHex == "#FF9500")
        #expect(design.duplicated(existingNames: []).checkmarkHex == "#FF9500")
    }
}
