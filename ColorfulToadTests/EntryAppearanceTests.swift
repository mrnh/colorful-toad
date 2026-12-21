import CoreGraphics
import Foundation
import SwiftData
import Testing
import UIKit
@testable import ColorfulToad

struct EntryAppearanceTests {
    @Test func hexParsesWithAndWithoutHash() throws {
        let a = try #require(HexColor.components(from: "#FF8000"))
        #expect(a.red == 1)
        #expect(abs(a.green - 128.0 / 255) < 0.0001)
        #expect(a.blue == 0)
        #expect(HexColor.components(from: "FF8000") != nil)
    }

    @Test(arguments: ["", "#12345", "#GGGGGG", "#1234567"])
    func invalidHexIsRejected(_ hex: String) {
        #expect(HexColor.components(from: hex) == nil)
    }

    @Test func hexRoundTrip() throws {
        let c = try #require(HexColor.components(from: "#34C759"))
        #expect(HexColor.string(red: c.red, green: c.green, blue: c.blue) == "#34C759")
    }

    @Test func hexStringClampsOutOfRange() {
        #expect(HexColor.string(red: 1.5, green: -0.2, blue: 0) == "#FF0000")
    }

    @Test func shapeSides() {
        #expect(EntryShape.circle.sides == nil)
        #expect(EntryShape.allCases.compactMap(\.sides) == [3, 4, 5, 6])
    }

    @Test(arguments: [3, 4, 5, 6])
    func polygonCornersLieOnCircle(sides: Int) {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let corners = RegularPolygon.corners(sides: sides, in: rect)
        #expect(corners.count == sides)
        for point in corners {
            let distance = hypot(point.x - 50, point.y - 50)
            #expect(abs(distance - 50) < 0.001)
        }
    }

    @Test func squareSitsFlat() {
        let corners = RegularPolygon.corners(sides: 4, in: CGRect(x: 0, y: 0, width: 100, height: 100))
        // Two corners share the top edge.
        let topY = corners.map(\.y).min()!
        #expect(corners.filter { abs($0.y - topY) < 0.001 }.count == 2)
    }

    @Test func defaultIconIsOffered() {
        #expect(EntryIcons.all.contains(EntryIcons.default))
        #expect(Set(EntryIcons.all).count == EntryIcons.all.count)
        #expect(EntryIcons.curated.count == 1000)
        // The bundled catalogue adds every other iOS 17 symbol.
        #expect(EntryIcons.all.count > 5000)
        #expect(Array(EntryIcons.all.prefix(1000)) == EntryIcons.curated)
        #expect(!EntryIcons.keywords.isEmpty)
    }

    /// Every offered name must be a real SF Symbol on this iOS version.
    @Test func everyIconExists() {
        let missing = EntryIcons.all.filter { UIImage(systemName: $0) == nil }
        #expect(missing.isEmpty, "Unknown SF Symbols: \(missing)")
    }

    @MainActor
    @Test func entryDefaultsAndUnknownShapeFallback() throws {
        let container = try ModelContainer(for: ListEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let entry = ListEntry(title: "A", sortIndex: 0)
        container.mainContext.insert(entry)
        #expect(entry.iconName == EntryIcons.default)
        #expect(entry.shape == .circle)
        #expect(entry.colorHex == HexColor.default)
        entry.shapeName = "dodecagon"
        #expect(entry.shape == .circle)
        entry.shape = .hexagon
        #expect(entry.shapeName == "hexagon")
    }
}

struct EntryContainerSizeTests {
    @Test func clampsToWidgetGrid() {
        let size = EntryContainerSize(width: 25, height: 0)
        #expect(size.width == 20)
        #expect(size.height == 1)
    }

    @Test func aspectRatioFollowsCells() {
        let oneByOne = EntryContainerSize(width: 1, height: 1)
        let twoByOne = EntryContainerSize(width: 2, height: 1)
        #expect(abs(twoByOne.aspectRatio - 2 * oneByOne.aspectRatio) < 0.0001)
        // The full grid has the widget content area's shape (306 × 126).
        #expect(abs(EntryContainerSize(width: 20, height: 8).aspectRatio - 306.0 / 126.0) < 0.0001)
    }

    @Test func fittedSizeStaysInsideBox() {
        let box = CGSize(width: 240, height: 120)
        let wide = EntryContainerPreview.fittedSize(aspectRatio: 4, in: box)
        #expect(wide.width == 240 && abs(wide.height - 60) < 0.0001)
        let tall = EntryContainerPreview.fittedSize(aspectRatio: 0.5, in: box)
        #expect(tall.height == 120 && abs(tall.width - 60) < 0.0001)
    }

    @MainActor
    @Test func entryDefaultsToOneCellAndStoresSize() throws {
        let container = try ModelContainer(for: ListEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let entry = ListEntry(title: "A", sortIndex: 0)
        container.mainContext.insert(entry)
        #expect(entry.containerSize == EntryContainerSize(width: 1, height: 1))
        entry.containerSize = EntryContainerSize(width: 3, height: 2)
        #expect(entry.containerWidth == 3 && entry.containerHeight == 2)
    }
}

struct IconSearchTests {
    let icons = ["heart.fill", "figure.run", "figure.walk", "arrow.up.circle.fill", "book.fill"]

    @Test func emptyQueryShowsEverything() {
        #expect(EntryIcons.matching("", in: icons) == icons)
        #expect(EntryIcons.matching("   ", in: icons) == icons)
    }

    @Test func everyWordMustMatch() {
        #expect(EntryIcons.matching("figure", in: icons) == ["figure.run", "figure.walk"])
        #expect(EntryIcons.matching("Figure Run", in: icons) == ["figure.run"])
        #expect(EntryIcons.matching("arrow.up", in: icons) == ["arrow.up.circle.fill"])
        #expect(EntryIcons.matching("zebra", in: icons).isEmpty)
    }

    @Test func keywordsAreSearchedToo() {
        let keywords = ["figure.run": ["jogging", "exercise"], "book.fill": ["reading"]]
        #expect(EntryIcons.matching("jog", in: icons, keywords: keywords) == ["figure.run"])
        #expect(EntryIcons.matching("Reading", in: icons, keywords: keywords) == ["book.fill"])
    }
}

struct StretchedShapeTests {
    @Test func onlyCircleAndRectangleStretch() {
        #expect(EntryShape.square.displayName == "Rectangle")
        #expect(EntryShape.circle.isStretchable && EntryShape.square.isStretchable)
        #expect(!EntryShape.triangle.isStretchable)
        #expect(EntryShape.primary + EntryShape.more == [.circle, .square, .triangle, .pentagon, .hexagon])
    }

    @Test func snapshotStretchesOnlyWithBothValues() {
        var habit = HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 3, height: 2)
        #expect(!habit.isShapeStretched)
        habit.shapeWidth = 2.5
        habit.shapeHeight = 1.5
        #expect(habit.isShapeStretched)
        habit.shapeName = "hexagon"
        #expect(!habit.isShapeStretched)
    }
}
