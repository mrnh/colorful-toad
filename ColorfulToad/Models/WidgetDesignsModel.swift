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
    private let url: URL
    private let reloadWidgets: () -> Void

    init(
        url: URL = WidgetDesignStorage.defaultURL,
        reloadWidgets: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    ) {
        self.url = url
        self.reloadWidgets = reloadWidgets
        self.designs = WidgetDesignStorage.load(from: url)
    }

    /// Picks up toggles flipped on the home screen while the app was in the background.
    func reload() {
        let stored = WidgetDesignStorage.load(from: url)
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

    private func persist() {
        do {
            try WidgetDesignStorage.save(designs, to: url)
        } catch {
            assertionFailure("Saving widget designs failed: \(error)")
        }
        reloadWidgets()
    }
}
