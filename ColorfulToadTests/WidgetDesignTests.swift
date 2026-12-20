import CoreGraphics
import Foundation
import Testing
@testable import ColorfulToad

struct WidgetDesignTests {
    @Test func newDesignIsEmpty() {
        let design = WidgetDesign.sample(name: "Widget 1")
        #expect(design.text.isEmpty)
        #expect(design.toggles.isEmpty)
        #expect(design.tiles.isEmpty)
        #expect(design.backgroundHex.isEmpty)
        #expect(design.margin == .standard)
    }

    @Test func backgroundAndMarginRoundTrip() throws {
        let design = WidgetDesign(name: "W", text: "", backgroundHex: "#112233", margin: .none)
        let decoded = try JSONDecoder().decode(WidgetDesign.self, from: JSONEncoder().encode(design))
        #expect(decoded.backgroundHex == "#112233")
        #expect(decoded.margin == .none)
    }

    @Test func decodesDesignSavedBeforeTiles() throws {
        let json = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"Old","text":"Hi","font":"serif","textSize":14,"toggles":[]}"#
        let design = try JSONDecoder().decode(WidgetDesign.self, from: Data(json.utf8))
        #expect(design.name == "Old")
        #expect(design.tiles.isEmpty)
    }

    @Test func addToggleStopsAtFive() {
        var design = WidgetDesign(name: "W", text: "")
        for _ in 0..<7 { design.addToggle() }
        #expect(design.toggles.count == WidgetDesign.maxToggles)
        #expect(!design.canAddToggle)
    }

    @Test func textSizeIsClamped() {
        var design = WidgetDesign(name: "W", text: "Hi", textSize: 99)
        #expect(design.clampedTextSize == WidgetDesign.textSizeRange.upperBound)
        design.textSize = 1
        #expect(design.clampedTextSize == WidgetDesign.textSizeRange.lowerBound)
    }

    @Test func uniqueNameAddsNumber() {
        #expect(WidgetDesign.uniqueName(base: "A", existing: []) == "A")
        #expect(WidgetDesign.uniqueName(base: "A", existing: ["A"]) == "A 2")
        #expect(WidgetDesign.uniqueName(base: "A", existing: ["A", "A 2"]) == "A 3")
    }

    @Test func duplicateGetsNewIDsAndCopyName() {
        var original = WidgetDesign.textAndToggleSample(name: "Morning")
        original.tiles = [WidgetTile(componentID: UUID(), column: 0, row: 0)]
        let copy = original.duplicated(existingNames: ["Morning"])
        #expect(copy.id != original.id)
        #expect(copy.toggles[0].id != original.toggles[0].id)
        #expect(copy.tiles[0].id != original.tiles[0].id)
        #expect(copy.tiles[0].componentID == original.tiles[0].componentID)
        #expect(copy.name == "Morning copy")
        #expect(copy.text == original.text)
    }
}

struct WidgetDesignStorageTests {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("designs-\(UUID().uuidString).json")

    @Test func missingFileLoadsEmpty() {
        #expect(WidgetDesignStorage.load(from: url).isEmpty)
    }

    @Test func saveAndLoadRoundTrip() throws {
        let designs = [WidgetDesign.sample(name: "A"), WidgetDesign(name: "B", text: "x", font: .serif, textSize: 14)]
        try WidgetDesignStorage.save(designs, to: url)
        #expect(WidgetDesignStorage.load(from: url) == designs)
    }

    @Test func flipToggleSavesNewState() throws {
        let design = WidgetDesign.textAndToggleSample(name: "A")
        try WidgetDesignStorage.save([design], to: url)
        let flipped = try WidgetDesignStorage.flipToggle(designID: design.id, toggleID: design.toggles[0].id, at: url)
        #expect(flipped)
        #expect(WidgetDesignStorage.load(from: url)[0].toggles[0].isOn)
    }

    @Test func flipToggleOfDeletedDesignDoesNothing() throws {
        try WidgetDesignStorage.save([], to: url)
        let flipped = try WidgetDesignStorage.flipToggle(designID: UUID(), toggleID: UUID(), at: url)
        #expect(!flipped)
    }
}

@MainActor
struct WidgetDesignsModelTests {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("model-\(UUID().uuidString).json")

    private func makeModel() -> (WidgetDesignsModel, () -> Int) {
        var reloads = 0
        let model = WidgetDesignsModel(url: url, reloadWidgets: { reloads += 1 })
        return (model, { reloads })
    }

    @Test func addPersistsAndReloadsWidgets() {
        let (model, reloads) = makeModel()
        model.add()
        model.add()
        #expect(model.designs.map(\.name) == ["Widget 1", "Widget 2"])
        #expect(WidgetDesignStorage.load(from: url).count == 2)
        #expect(reloads() == 2)
    }

    @Test func renameIgnoresBlankNames() {
        let (model, _) = makeModel()
        let design = model.add()
        model.rename(id: design.id, to: "   ")
        #expect(model.designs[0].name == "Widget 1")
        model.rename(id: design.id, to: "  Morning ")
        #expect(model.designs[0].name == "Morning")
    }

    @Test func duplicateInsertsBelowOriginal() {
        let (model, _) = makeModel()
        let first = model.add()
        model.add()
        model.duplicate(id: first.id)
        #expect(model.designs.map(\.name) == ["Widget 1", "Widget 1 copy", "Widget 2"])
    }

    @Test func deleteAndMove() {
        let (model, _) = makeModel()
        let a = model.add()
        model.add()
        model.add()
        model.move(fromOffsets: [0], toOffset: 3)
        #expect(model.designs.map(\.name) == ["Widget 2", "Widget 3", "Widget 1"])
        model.delete(id: a.id)
        #expect(model.designs.map(\.name) == ["Widget 2", "Widget 3"])
        #expect(WidgetDesignStorage.load(from: url).map(\.name) == ["Widget 2", "Widget 3"])
    }

    @Test func reloadPicksUpChangesMadeOutsideTheApp() throws {
        let (model, _) = makeModel()
        var design = model.add()
        design.tiles = [WidgetTile(componentID: UUID(), column: 1, row: 2)]
        try WidgetDesignStorage.save([design], to: url)
        model.reload()
        #expect(model.designs[0].tiles.count == 1)
    }
}

struct WidgetGuidesTests {
    @Test func gridDividesIntoQuartersAndEighths() {
        #expect(WidgetGuides.rows == 4)
        #expect(WidgetGuides.columns == 8)
    }

    @Test func pathCoversContentArea() {
        let rect = CGRect(x: 0, y: 0, width: 300, height: 120)
        let bounds = WidgetGuides().path(in: rect).boundingRect
        #expect(abs(bounds.width - 300) < 0.001)
        #expect(abs(bounds.height - 120) < 0.001)
    }
}
