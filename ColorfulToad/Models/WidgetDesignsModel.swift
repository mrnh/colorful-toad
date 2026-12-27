import Foundation
import Observation
import SwiftUI
import WidgetKit

/// The app's view of the widget designs. Every change is saved right away
/// and the home screen widgets are asked to refresh.
@MainActor
@Observable
final class WidgetDesignsModel {
    private(set) var designs: [WidgetDesign]
    /// False while the saved designs couldn't be read; then nothing may overwrite them.
    private var isLoaded: Bool
    private let url: URL
    private let reloadWidgets: () -> Void

    init(
        url: URL = WidgetDesignStorage.defaultURL,
        reloadWidgets: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    ) {
        self.url = url
        self.reloadWidgets = reloadWidgets
        let stored = try? WidgetDesignStorage.read(from: url)
        self.designs = stored ?? []
        self.isLoaded = stored != nil
    }

    /// Picks up toggles flipped on the home screen while the app was in the background.
    func reload() {
        guard isLoaded else {
            loadLate()
            return
        }
        // Unreadable right now: keep what is known.
        guard let stored = try? WidgetDesignStorage.read(from: url) else { return }
        if stored != designs { designs = stored }
    }

    func design(id: UUID) -> WidgetDesign? {
        designs.first { $0.id == id }
    }

    @discardableResult
    func add(size: WidgetSize = .medium) -> WidgetDesign {
        let name = WidgetDesign.uniqueName(base: "Widget \(designs.count + 1)", existing: designs.map(\.name))
        let design = WidgetDesign.sample(name: name, size: size)
        designs.append(design)
        persist()
        return design
    }

    func update(_ design: WidgetDesign) {
        guard let index = designs.firstIndex(where: { $0.id == design.id }), designs[index] != design else { return }
        designs[index] = design
        persist()
    }

    func rename(id: UUID, to name: String) {
        guard var design = design(id: id) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        design.name = trimmed
        update(design)
    }

    func duplicate(id: UUID) {
        guard let index = designs.firstIndex(where: { $0.id == id }) else { return }
        let copy = designs[index].duplicated(existingNames: designs.map(\.name))
        designs.insert(copy, at: index + 1)
        persist()
    }

    func delete(id: UUID) {
        designs.removeAll { $0.id == id }
        persist()
    }

    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        designs.move(fromOffsets: source, toOffset: destination)
        persist()
    }

    func flipToggle(designID: UUID, toggleID: UUID) {
        guard var design = design(id: designID),
              let index = design.toggles.firstIndex(where: { $0.id == toggleID })
        else { return }
        design.toggles[index].isOn.toggle()
        update(design)
    }

    /// Tries again to read designs that couldn't be read at launch, and keeps any added since.
    private func loadLate() {
        guard let stored = try? WidgetDesignStorage.read(from: url) else { return }
        let storedIDs = Set(stored.map(\.id))
        designs = stored + designs.filter { !storedIDs.contains($0.id) }
        isLoaded = true
    }

    private func persist() {
        if !isLoaded { loadLate() }
        guard isLoaded else { return }
        do {
            try WidgetDesignStorage.save(designs, to: url)
        } catch {
            assertionFailure("Saving widget designs failed: \(error)")
        }
        reloadWidgets()
    }
}
