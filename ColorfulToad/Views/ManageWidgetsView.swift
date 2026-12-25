import SwiftUI

/// List of the user's widget designs, each shown as it looks on the home screen.
struct ManageWidgetsView: View {
    @Environment(WidgetDesignsModel.self) private var model
    @Environment(\.widgetComponents) private var components

    @State private var designPendingDeletion: WidgetDesign?
    @State private var designBeingRenamed: WidgetDesign?
    @State private var newName = ""
    @State private var openedDesignID: UUID?
    @State private var editMode: EditMode = .inactive

    private var isEditing: Bool { editMode.isEditing }

    var body: some View {
        List {
            ForEach(model.designs) { design in
                // A button rather than a NavigationLink, so the row has no chevron.
                Button {
                    openedDesignID = design.id
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(design.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            if !WidgetGridLayout.misplacedTiles(in: design.tiles, components: components, grid: design.size).isEmpty {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                    .padding(.trailing, 8)
                                    .accessibilityLabel("Some items no longer fit. Open the widget to fix them.")
                            }
                        }
                        WidgetCard(design: design)
                    }
                    .padding(.vertical, 6)
                }
                .tint(.primary)
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    // Not role: .destructive, which would remove the row before the user confirms.
                    Button("Delete", systemImage: "trash") { designPendingDeletion = design }
                        .tint(.red)
                    Button("Rename", systemImage: "pencil") { startRenaming(design) }
                        .tint(.blue)
                }
                .swipeActions(edge: .leading) {
                    Button("Duplicate", systemImage: "plus.square.on.square") { model.duplicate(id: design.id) }
                        .tint(.indigo)
                }
                .contextMenu {
                    Button("Rename", systemImage: "pencil") { startRenaming(design) }
                    Button("Duplicate", systemImage: "plus.square.on.square") { model.duplicate(id: design.id) }
                    Button("Delete", systemImage: "trash", role: .destructive) { designPendingDeletion = design }
                }
            }
            .onDelete { offsets in
                if let index = offsets.first { designPendingDeletion = model.designs[index] }
            }
            .onMove { source, destination in
                model.move(fromOffsets: source, toOffset: destination)
            }
        }
        .environment(\.editMode, $editMode)
        .overlay {
            if model.designs.isEmpty {
                ContentUnavailableView("No widgets yet", systemImage: "square.grid.2x2", description: Text("Tap + to design one."))
            }
        }
        .frogTitle("Widgets")
        .navigationDestination(item: $openedDesignID) { id in
            EditWidgetView(designID: id)
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                // Same text button as on Habits ("Edit" / "Done"), not the system checkmark.
                if !model.designs.isEmpty || isEditing {
                    Button(isEditing ? "Done" : "Edit") {
                        withAnimation { editMode = isEditing ? .inactive : .active }
                    }
                    .fontWeight(isEditing ? .semibold : .regular)
                }
                // The size is chosen here and stays: components may not fit another size.
                Menu {
                    ForEach(WidgetSize.allCases) { size in
                        Button("\(size.displayName) (\(size.iconGrid))") {
                            openedDesignID = model.add(size: size).id
                        }
                    }
                } label: {
                    Label("Add Widget", systemImage: "plus")
                }
            }
        }
        .alert(
            "Delete “\(designPendingDeletion?.name ?? "")”?",
            isPresented: Binding(
                get: { designPendingDeletion != nil },
                set: { if !$0 { designPendingDeletion = nil } }
            )
        ) {
            Button("Delete", role: .destructive) {
                if let design = designPendingDeletion { model.delete(id: design.id) }
                designPendingDeletion = nil
            }
            Button("Cancel", role: .cancel) { designPendingDeletion = nil }
        } message: {
            Text("Home screen widgets showing it will ask you to choose another one.")
        }
        .alert(
            "Rename widget",
            isPresented: Binding(
                get: { designBeingRenamed != nil },
                set: { if !$0 { designBeingRenamed = nil } }
            )
        ) {
            TextField("Name", text: $newName)
            Button("Save") {
                if let design = designBeingRenamed { model.rename(id: design.id, to: newName) }
                designBeingRenamed = nil
            }
            Button("Cancel", role: .cancel) { designBeingRenamed = nil }
        }
    }

    private func startRenaming(_ design: WidgetDesign) {
        newName = design.name
        designBeingRenamed = design
    }
}

#Preview {
    NavigationStack {
        ManageWidgetsView()
    }
    .environment(WidgetDesignsModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-designs.json")))
}
