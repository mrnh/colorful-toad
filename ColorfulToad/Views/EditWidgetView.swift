import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Visual editor for one widget design. Changes are saved as you make them.
struct EditWidgetView: View {
    @Environment(WidgetDesignsModel.self) private var model
    let designID: UUID

    var body: some View {
        if let design = model.design(id: designID) {
            EditWidgetForm(design: design) { model.update($0) }
        } else {
            ContentUnavailableView("Widget not found", systemImage: "questionmark.square.dashed")
        }
    }
}

/// What is dragged in the widget editor: a habit from the list or a tile already on the widget.
enum WidgetDragItem: Equatable {
    case habit(UUID)
    case tile(UUID)

    /// Travels with the drag as the item provider's name, so drop targets know what is dragged.
    var payload: String {
        switch self {
        case .habit(let id): "habit:\(id.uuidString)"
        case .tile(let id): "tile:\(id.uuidString)"
        }
    }

    /// What is being dragged after the drag of `self` ended, given what was dragged (`current`).
    func stateAfterEnding(current: WidgetDragItem?) -> WidgetDragItem? {
        current == self ? nil : current
    }

    init?(payload: String?) {
        guard let payload,
              let separator = payload.firstIndex(of: ":"),
              let id = UUID(uuidString: String(payload[payload.index(after: separator)...]))
        else { return nil }
        switch payload[..<separator] {
        case "habit": self = .habit(id)
        case "tile": self = .tile(id)
        default: return nil
        }
    }
}

private struct EditWidgetForm: View {
    /// Text, font, size and toggle settings are hidden for now (kept for later use).
    private static let showsDetailSettings = false

    @State private var design: WidgetDesign
    @State private var isRenaming = false
    @State private var newName = ""
    let onChange: (WidgetDesign) -> Void

    init(design: WidgetDesign, onChange: @escaping (WidgetDesign) -> Void) {
        _design = State(initialValue: design)
        self.onChange = onChange
    }

    @Query(sort: \ListEntry.sortIndex) private var entries: [ListEntry]
    @Environment(\.habitSnapshots) private var habits

    /// What is being dragged right now (set when a drag starts).
    @State private var dragging: DragItem?
    /// The cells the dragged item would cover if dropped now.
    @State private var hoverArea: WidgetGridLayout.Area?

    typealias DragItem = WidgetDragItem

    var body: some View {
        List {
            Section {
                ForEach(entries) { entry in
                    HabitSourceRow(entry: entry)
                        .onDrag {
                            startDrag(.habit(entry.habitID))
                        } preview: {
                            dragPreview(for: entry.snapshot)
                        }
                }
            } header: {
                Text("Habits")
            } footer: {
                Text(entries.isEmpty
                     ? "Add habits on the Habits tab first."
                     : "Touch and hold a habit, then drag it onto the widget. A habit can be added more than once.")
            }

            if Self.showsDetailSettings {
                detailSettings
            }
        }
        // Releasing a drag anywhere else on the screen just ends it.
        .onDrop(of: [.text], isTargeted: nil) { _ in
            endDrag()
            return false
        }
        // The canvas stays pinned under the title bar; the habits scroll underneath.
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 8) {
                WidgetFrame { canvas }
                if case .tile = dragging {
                    bin
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
            // Released next to the widget: nothing is placed.
            .onDrop(of: [.text], isTargeted: nil) { _ in
                endDrag()
                return false
            }
            .background(.bar)
            .animation(.default, value: dragging)
        }
        // The widget's name is the title; tap it to rename.
        .navigationTitle(design.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Button {
                    newName = design.name
                    isRenaming = true
                } label: {
                    Text(design.name)
                        .font(.headline)
                        .lineLimit(1)
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Renames the widget")
            }
        }
        // Keyboard: swipe down on the form, or press Return, to close it.
        .scrollDismissesKeyboard(.interactively)
        .alert("Rename widget", isPresented: $isRenaming) {
            TextField("Name", text: $newName)
            Button("Save") {
                let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { design.name = trimmed }
            }
            Button("Cancel", role: .cancel) {}
        }
        .onChange(of: design) { _, newValue in
            onChange(newValue)
        }
    }

    // MARK: - Canvas

    private var canvas: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                WidgetGuidesOverlay()

                if let hoverArea {
                    let frame = WidgetGridLayout.frame(of: hoverArea, in: proxy.size)
                    RoundedRectangle(cornerRadius: 6)
                        .fill((canPlace(hoverArea) ? Color.accentColor : Color.red).opacity(0.3))
                        .frame(width: frame.width, height: frame.height)
                        .offset(x: frame.minX, y: frame.minY)
                        .allowsHitTesting(false)
                }

                ForEach(design.tiles) { tile in
                    if let habit = habits[tile.habitID] {
                        let frame = WidgetGridLayout.frame(of: area(of: tile, habit: habit), in: proxy.size)
                        HabitTileView(habit: habit, showsOutline: true)
                            .frame(width: frame.width, height: frame.height)
                            .contentShape(.rect)
                            .opacity(dragging == .tile(tile.id) ? 0.3 : 1)
                            // UIKit drag, so the bin hides however the drag ends.
                            .overlay {
                                TileDragHandle(
                                    begin: { startDrag(.tile(tile.id)) },
                                    end: { dragEnded(.tile(tile.id)) },
                                    preview: HabitTileView(habit: habit)
                                        .frame(width: frame.width, height: frame.height)
                                )
                            }
                            .offset(x: frame.minX, y: frame.minY)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            .contentShape(.rect)
            .onDrop(of: [.text], delegate: CanvasDropDelegate(
                size: proxy.size,
                hoverArea: $hoverArea,
                identify: { info in identify(info.itemProviders(for: [.text])) },
                area: { point in draggedArea(at: point, in: proxy.size) },
                canPlace: canPlace,
                commit: place,
                finish: endDrag
            ))
        }
    }

    /// Red bin below the widget while a placed tile is dragged; dropping it there removes it.
    private var bin: some View {
        Image(systemName: "trash.fill")
            .font(.title2)
            .foregroundStyle(.white)
            .frame(width: 56, height: 56)
            .background(Color.red, in: .circle)
            .onDrop(of: [.text], isTargeted: nil) { providers in
                identify(providers)
                if case .tile(let id) = dragging {
                    design.tiles.removeAll { $0.id == id }
                }
                endDrag()
                return true
            }
            .accessibilityLabel("Remove from widget")
            .transition(.scale.combined(with: .opacity))
    }

    private func dragPreview(for habit: HabitSnapshot) -> some View {
        HabitTileView(habit: habit)
            .frame(width: CGFloat(habit.width) * 38, height: CGFloat(habit.height) * 32)
    }

    // MARK: - Drag logic

    private func startDrag(_ item: DragItem) -> NSItemProvider {
        dragging = item
        let provider = NSItemProvider(object: item.payload as NSString)
        provider.suggestedName = item.payload
        return provider
    }

    /// SwiftUI can run a list row's drag handler for a different row than the one lifted,
    /// so `dragging` may name the wrong habit. The drag's own payload is the truth.
    private func identify(_ providers: [NSItemProvider]) {
        guard let item = DragItem(payload: providers.first?.suggestedName),
              item != dragging else { return }
        dragging = item
    }

    /// A drag ended anywhere: forget it, unless another drag has started since.
    private func dragEnded(_ item: DragItem) {
        guard let next = item.stateAfterEnding(current: dragging) else {
            endDrag()
            return
        }
        dragging = next
    }

    private func endDrag() {
        dragging = nil
        hoverArea = nil
    }

    private func area(of tile: WidgetTile, habit: HabitSnapshot) -> WidgetGridLayout.Area {
        .init(column: tile.column, row: tile.row, width: habit.width, height: habit.height)
    }

    private var draggedHabit: HabitSnapshot? {
        switch dragging {
        case .habit(let id): habits[id]
        case .tile(let id): design.tiles.first { $0.id == id }.flatMap { habits[$0.habitID] }
        case nil: nil
        }
    }

    /// The cells the dragged item would cover with its top-left corner in the cell under `point`.
    private func draggedArea(at point: CGPoint, in size: CGSize) -> WidgetGridLayout.Area? {
        guard let habit = draggedHabit else { return nil }
        let cell = WidgetGridLayout.cell(at: point, in: size)
        return .init(column: cell.column, row: cell.row, width: habit.width, height: habit.height)
    }

    private func canPlace(_ area: WidgetGridLayout.Area) -> Bool {
        var ignored: UUID?
        if case .tile(let id) = dragging { ignored = id }
        let occupied = WidgetGridLayout.areas(of: design.tiles, habits: habits, ignoring: ignored)
        return WidgetGridLayout.canPlace(area, avoiding: occupied)
    }

    private func place(_ area: WidgetGridLayout.Area) {
        switch dragging {
        case .habit(let habitID):
            design.tiles.append(WidgetTile(habitID: habitID, column: area.column, row: area.row))
        case .tile(let id):
            if let index = design.tiles.firstIndex(where: { $0.id == id }) {
                design.tiles[index].column = area.column
                design.tiles[index].row = area.row
            }
        case nil:
            break
        }
    }

    /// Text, font, size and toggles. Not shown at the moment (`showsDetailSettings`).
    @ViewBuilder
    private var detailSettings: some View {
        Section("Text") {
            TextField("Text (optional)", text: $design.text)
                .submitLabel(.done)
            FontDropdown(selection: $design.font)
            VStack(alignment: .leading) {
                Text("Size: \(Int(design.textSize)) pt")
                Slider(value: $design.textSize, in: WidgetDesign.textSizeRange, step: 1) {
                    Text("Size")
                } minimumValueLabel: {
                    Image(systemName: "textformat.size.smaller")
                } maximumValueLabel: {
                    Image(systemName: "textformat.size.larger")
                }
            }
        }

        Section {
            ForEach($design.toggles) { $toggle in
                ToggleEditorRow(toggle: $toggle)
            }
            .onDelete { design.toggles.remove(atOffsets: $0) }
            .onMove { design.toggles.move(fromOffsets: $0, toOffset: $1) }

            Button("Add toggle", systemImage: "plus.circle") {
                design.addToggle()
            }
            .disabled(!design.canAddToggle)
        } header: {
            Text("Toggles (\(design.toggles.count) of \(WidgetDesign.maxToggles))")
        } footer: {
            Text("Swipe a toggle to remove it.")
        }
    }
}

private struct ToggleEditorRow: View {
    @Binding var toggle: WidgetToggle

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Toggle name", text: $toggle.name)
                .submitLabel(.done)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(WidgetColor.allCases) { color in
                        Circle()
                            .fill(color.color)
                            .frame(width: 28, height: 28)
                            .overlay {
                                if color == toggle.color {
                                    Image(systemName: "checkmark")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                            .contentShape(.circle)
                            .onTapGesture { toggle.color = color }
                            .accessibilityLabel(color.displayName)
                            .accessibilityAddTraits(color == toggle.color ? [.isButton, .isSelected] : .isButton)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Drop-down for the font, with every option written in its own style.
/// iOS system menus ignore custom fonts, so this uses a small popover instead of a Menu.
private struct FontDropdown: View {
    @Binding var selection: WidgetFontStyle
    @State private var isOpen = false

    var body: some View {
        HStack {
            Text("Font")
            Spacer()
            Button {
                isOpen = true
            } label: {
                HStack(spacing: 4) {
                    Text(selection.displayName)
                        .font(selection.font(size: 17))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.footnote.weight(.semibold))
                }
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Font")
            .accessibilityValue(selection.displayName)
            .popover(isPresented: $isOpen, arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(WidgetFontStyle.allCases) { style in
                        Button {
                            selection = style
                            isOpen = false
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .opacity(style == selection ? 1 : 0)
                                Text(style.displayName)
                                    .font(style.font(size: 17))
                                Spacer(minLength: 0)
                            }
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(style == selection ? .isSelected : [])
                        if style != WidgetFontStyle.allCases.last {
                            Divider()
                        }
                    }
                }
                .frame(width: 220)
                .padding(.vertical, 4)
                .presentationCompactAdaptation(.popover)
            }
        }
    }
}

/// Tracks a drag over the canvas: highlights the cells it would cover and places it on drop.
private struct CanvasDropDelegate: DropDelegate {
    let size: CGSize
    @Binding var hoverArea: WidgetGridLayout.Area?
    /// Reads which habit or tile is dragged from the drag itself.
    let identify: (DropInfo) -> Void
    let area: (CGPoint) -> WidgetGridLayout.Area?
    let canPlace: (WidgetGridLayout.Area) -> Bool
    let commit: (WidgetGridLayout.Area) -> Void
    let finish: () -> Void

    func dropEntered(info: DropInfo) {
        identify(info)
        hoverArea = area(info.location)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        identify(info)
        let newArea = area(info.location)
        if newArea != hoverArea { hoverArea = newArea }
        let allowed = newArea.map(canPlace) ?? false
        return DropProposal(operation: allowed ? .move : .forbidden)
    }

    func dropExited(info: DropInfo) {
        hoverArea = nil
    }

    func performDrop(info: DropInfo) -> Bool {
        defer { finish() }
        identify(info)
        guard let target = area(info.location), canPlace(target) else { return false }
        commit(target)
        return true
    }
}

/// A habit in the list below the canvas: badge, title and size.
private struct HabitSourceRow: View {
    let entry: ListEntry

    var body: some View {
        HStack(spacing: 12) {
            EntryBadge(iconName: entry.iconName, shape: entry.shape, color: HexColor.color(from: entry.colorHex), size: 30)
            Text(entry.title)
            Spacer()
            Text("\(entry.containerWidth)×\(entry.containerHeight)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .contentShape(.rect)
    }
}
