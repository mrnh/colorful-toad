import Foundation
import Testing
@testable import ColorfulToad

/// Files with the user's designs and habit statuses are never replaced by empty ones.
@MainActor
struct SafeJSONFileTests {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("safe-\(UUID().uuidString).json")

    @Test func missingFileIsEmpty() throws {
        #expect(try WidgetDesignStorage.read(from: url).isEmpty)
    }

    @Test func damagedFileFallsBackToTheVersionBefore() throws {
        let first = [WidgetDesign.sample(name: "A")]
        try WidgetDesignStorage.save(first, to: url)
        try WidgetDesignStorage.save(first + [WidgetDesign.sample(name: "B")], to: url)
        try Data("damaged".utf8).write(to: url)
        #expect(WidgetDesignStorage.load(from: url) == first)
    }

    @Test func savingOverADamagedFileKeepsACopyAndTheBackup() throws {
        try WidgetDesignStorage.save([.sample(name: "A")], to: url)
        try WidgetDesignStorage.save([.sample(name: "B")], to: url)
        try Data("damaged".utf8).write(to: url)
        try WidgetDesignStorage.save([.sample(name: "C")], to: url)
        #expect(try Data(contentsOf: SafeJSONFile.damagedURL(for: url)) == Data("damaged".utf8))
        #expect(WidgetDesignStorage.load(from: SafeJSONFile.backupURL(for: url)).map(\.name) == ["A"])
        #expect(WidgetDesignStorage.load(from: url).map(\.name) == ["C"])
    }

    /// A folder in place of the file: it exists but can't be read, like a file on a locked iPhone.
    @Test func unreadableFileIsNotOverwritten() throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        #expect(throws: (any Error).self) { try WidgetDesignStorage.read(from: url) }
        #expect(throws: (any Error).self) { try WidgetDesignStorage.save([], to: url) }
        let habit = HabitSnapshot(id: UUID(), title: "H", iconName: "star.fill", shapeName: "circle",
                                  colorHex: "#34C759", width: 1, height: 1)
        #expect(throws: (any Error).self) { try HabitStatusStorage.toggle(habit, at: url) }
    }

    @Test func designsReadableLaterAreKeptTogetherWithNewOnes() throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let model = WidgetDesignsModel(url: url, reloadWidgets: {})
        model.add() // can't be saved yet
        #expect(model.designs.count == 1)
        try FileManager.default.removeItem(at: url)
        try WidgetDesignStorage.save([.sample(name: "Old")], to: url)
        model.add()
        #expect(model.designs.first?.name == "Old")
        #expect(model.designs.count == 3)
        #expect(WidgetDesignStorage.load(from: url) == model.designs)
    }
}

struct RefreshQueueTests {
    @Test func requestsAreCollectedOnce() {
        var queue = RefreshQueue<String>()
        queue.add(["a"], force: false)
        queue.add(["a", "b"], force: false)
        let next = queue.next()
        #expect(Set(next?.items ?? []) == ["a", "b"])
        #expect(next?.force == false)
        let rest = queue.next()
        #expect(rest == nil)
    }

    @Test func justCheckedItemsAreSkippedUnlessForced() {
        var queue = RefreshQueue<String>()
        queue.add(["a", "b"], force: false)
        let first = queue.next(tried: ["a"])
        #expect(first?.items == ["b"])
        queue.add(["a"], force: true)
        let next = queue.next(tried: ["a"])
        #expect(next?.items == ["a"])
        #expect(next?.force == true)
    }
}

struct WidgetTapTests {
    @Test func onlyAReloadRightAfterATapCounts() throws {
        let name = "tap-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let now = Date.now
        #expect(!WidgetTap.isRecent(at: now, in: defaults))
        WidgetTap.record(at: now, in: defaults)
        #expect(WidgetTap.isRecent(at: now.addingTimeInterval(1), in: defaults))
        #expect(!WidgetTap.isRecent(at: now.addingTimeInterval(60), in: defaults))
    }
}
