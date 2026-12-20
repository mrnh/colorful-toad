import SwiftUI
import UIKit

/// Makes a placed tile draggable through UIKit, which reports the end of every drag:
/// a drop, a cancel, or a release where nothing accepts it (such as the navigation bar).
/// SwiftUI's `onDrag` has no such callback, so the bin could stay visible after those.
/// The drag carries the same item provider as before, so the SwiftUI drop targets keep working.
struct TileDragHandle<Preview: View>: UIViewRepresentable {
    /// Called when the drag lifts; returns the item provider to drag.
    let begin: () -> NSItemProvider
    /// Called once the drag has ended, however it ended.
    let end: () -> Void
    /// What the lifted tile looks like.
    let preview: Preview

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.addInteraction(UIDragInteraction(delegate: context.coordinator))
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.begin = begin
        context.coordinator.end = end
        context.coordinator.preview = AnyView(preview)
    }

    final class Coordinator: NSObject, UIDragInteractionDelegate {
        var begin: (() -> NSItemProvider)?
        var end: (() -> Void)?
        var preview: AnyView?

        func dragInteraction(_ interaction: UIDragInteraction,
                             itemsForBeginning session: UIDragSession) -> [UIDragItem] {
            guard let begin else { return [] }
            return [UIDragItem(itemProvider: begin())]
        }

        func dragInteraction(_ interaction: UIDragInteraction,
                             previewForLifting item: UIDragItem,
                             session: UIDragSession) -> UITargetedDragPreview? {
            guard let view = interaction.view, let preview else { return nil }
            let host = UIHostingController(rootView: preview)
            host.view.backgroundColor = .clear
            host.view.frame = view.bounds
            let parameters = UIDragPreviewParameters()
            parameters.backgroundColor = .clear
            let target = UIDragPreviewTarget(container: view,
                                             center: CGPoint(x: view.bounds.midX, y: view.bounds.midY))
            return UITargetedDragPreview(view: host.view, parameters: parameters, target: target)
        }

        func dragInteraction(_ interaction: UIDragInteraction,
                             session: UIDragSession,
                             didEndWith operation: UIDropOperation) {
            end?()
        }
    }
}
