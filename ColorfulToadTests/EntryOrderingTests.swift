import Foundation
import SwiftData
import Testing
@testable import ColorfulToad

@MainActor
struct EntryOrderingTests {
    let container: ModelContainer

    init() throws {
        container = try ModelContainer(
            for: ListEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func makeEntries(_ titles: [String]) -> [ListEntry] {
        titles.enumerated().map { index, title in
            let entry = ListEntry(title: title, sortIndex: index)
            container.mainContext.insert(entry)
            return entry
        }
    }

    private func titlesInOrder(_ entries: [ListEntry]) -> [String] {
        entries.sorted { $0.sortIndex < $1.sortIndex }.map(\.title)
    }

    @Test func nextSortIndexIsZeroForEmptyList() {
        #expect(EntryOrdering.nextSortIndex(after: [ListEntry]()) == 0)
    }

    @Test func nextSortIndexFollowsHighestIndex() {
        let entries = makeEntries(["A", "B", "C"])
        entries[1].sortIndex = 7
        #expect(EntryOrdering.nextSortIndex(after: entries) == 8)
    }

    @Test func moveFirstToEnd() {
        let entries = makeEntries(["A", "B", "C"])
        EntryOrdering.move(entries, fromOffsets: [0], toOffset: 3)
        #expect(titlesInOrder(entries) == ["B", "C", "A"])
        #expect(entries.map(\.sortIndex).sorted() == [0, 1, 2])
    }

    @Test func moveLastToTop() {
        let entries = makeEntries(["A", "B", "C"])
        EntryOrdering.move(entries, fromOffsets: [2], toOffset: 0)
        #expect(titlesInOrder(entries) == ["C", "A", "B"])
    }

    @Test func moveRenumbersGaps() {
        let entries = makeEntries(["A", "B", "C"])
        entries[0].sortIndex = 0
        entries[1].sortIndex = 5
        entries[2].sortIndex = 9
        EntryOrdering.move(entries, fromOffsets: [1], toOffset: 0)
        #expect(titlesInOrder(entries) == ["B", "A", "C"])
        #expect(entries.map(\.sortIndex).sorted() == [0, 1, 2])
    }

    @Test(arguments: [
        ("Milk", "Milk"),
        ("  Milk  ", "Milk"),
        ("\n", nil),
        ("", nil),
    ] as [(String, String?)])
    func normalizedTitle(input: String, expected: String?) {
        #expect(EntryOrdering.normalizedTitle(input) == expected)
    }
}

@MainActor
struct EntryDuplicateTests {
    @Test func duplicateGoesBelowOriginalWithAllSettings() throws {
        let container = try ModelContainer(for: ListEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let a = ListEntry(title: "A", sortIndex: 0, iconName: "book.fill", shape: .hexagon, colorHex: "#FF0000", recurrence: .monthly(day: 3))
        a.containerSize = EntryContainerSize(width: 2, height: 3)
        let b = ListEntry(title: "B", sortIndex: 1)
        [a, b].forEach(container.mainContext.insert)

        let copy = EntryOrdering.makeDuplicate(of: a, in: [a, b])
        container.mainContext.insert(copy)

        #expect(copy.title == "A copy")
        #expect(copy.sortIndex == 1)
        #expect(b.sortIndex == 2)
        #expect(copy.iconName == "book.fill" && copy.shape == .hexagon && copy.colorHex == "#FF0000")
        #expect(copy.recurrence == .monthly(day: 3))
        #expect(copy.containerSize == EntryContainerSize(width: 2, height: 3))
    }

    @Test func secondDuplicateGetsNumberedName() throws {
        let container = try ModelContainer(for: ListEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let a = ListEntry(title: "A", sortIndex: 0)
        let aCopy = ListEntry(title: "A copy", sortIndex: 1)
        [a, aCopy].forEach(container.mainContext.insert)
        #expect(EntryOrdering.makeDuplicate(of: a, in: [a, aCopy]).title == "A copy 2")
    }
}
