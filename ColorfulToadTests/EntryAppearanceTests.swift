import CoreGraphics
import Foundation
import SwiftData
import Testing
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
