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

/// What is dragged in the widget editor: a component (habit or text) from the lists,
/// or a tile already on the widget.
enum WidgetDragItem: Equatable {
    case component(UUID)
    case tile(UUID)

    /// Travels with the drag as the item provider's name, so drop targets know what is dragged.
    var payload: String {
        switch self {
        case .component(let id): "component:\(id.uuidString)"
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
        case "component": self = .component(id)
        case "tile": self = .tile(id)
        default: return nil
        }
    }
}

private struct EditWidgetForm: View {
    /// Text, font, size and toggle settings are hidden for now (kept for later use).
    private static let showsDetailSettings = false

    @State private var design: WidgetDesign
    @State private var isShowingSettings = false
    /// Collapsible sections, expanded by default.
    @State private var showsHabits = true
    @State private var showsTexts = true
    @State private var showsIntelligent = true
    let onChange: (WidgetDesign) -> Void

    init(design: WidgetDesign, onChange: @escaping (WidgetDesign) -> Void) {
        _design = State(initialValue: design)
        self.onChange = onChange
    }

    @Query(sort: \ListEntry.sortIndex) private var allEntries: [ListEntry]
    /// Normal habits; GitHub and Duolingo components are under Intelligent Components.
    private var entries: [ListEntry] { allEntries.filter { !$0.isOnline } }
    private var onlineEntries: [ListEntry] { allEntries.filter(\.isOnline) }
    @Query(sort: \TextComponent.sortIndex) private var texts: [TextComponent]
    @Environment(\.widgetComponents) private var components

    /// What is being dragged right now (set when a drag starts).
    @State private var dragging: DragItem?
    /// The cells the dragged item would cover if dropped now.
    @State private var hoverArea: WidgetGridLayout.Area?

    typealias DragItem = WidgetDragItem

    private var plainTexts: [TextComponent] { texts.filter { $0.kind == .text } }
    private var intelligentTexts: [TextComponent] { texts.filter { $0.kind.isIntelligent } }

    /// Habits (normal or GitHub) to drag onto the widget. All items share one list row, and a
    /// list row only lets its first SwiftUI .onDrag start; a UIKit drag per item works for all.
    private func habitSources(_ list: [ListEntry]) -> some View {
        FlowLayout(spacing: 12) {
            ForEach(list) { entry in
                let habit = entry.snapshot
                let fits = design.size.fits(width: habit.width, height: habit.height)
                ComponentSourceItem(name: habit.title, width: habit.width, height: habit.height, cellSize: cellSize, fits: fits) {
                    HabitTileView(habit: habit, showsOutline: true)
                }
                .overlay {
                    // Too large for this widget: greyed out and can't be dragged.
                    if fits { TileDragHandle(
                        begin: { startDrag(.component(habit.id)) },
                        end: { dragEnded(.component(habit.id)) },
                        preview: dragPreview(width: habit.width, height: habit.height) {
                            HabitTileView(habit: habit)
                        }
                    ) }
                }
            }
        }
        .padding(.vertical, 6)
    }

    /// Text components (plain or date) to drag onto the widget, one UIKit drag per item
    /// (see the habits section).
    private func textSources(_ list: [TextComponent]) -> some View {
        FlowLayout(spacing: 12) {
            ForEach(list) { component in
                let text = component.snapshot
                let date = components.date
                let fits = design.size.fits(width: text.width, height: text.height)
                ComponentSourceItem(name: text.name, width: text.width, height: text.height, cellSize: cellSize, fits: fits) {
                    TextTileView(text: text, showsOutline: true, date: date)
                }
                .overlay {
                    if fits { TileDragHandle(
                        begin: { startDrag(.component(text.id)) },
                        end: { dragEnded(.component(text.id)) },
                        preview: dragPreview(width: text.width, height: text.height) {
                            TextTileView(text: text, date: date)
                        }
                    ) }
                }
            }
        }
        .padding(.vertical, 6)
    }

    var body: some View {
        List {
            Section {
                if showsHabits {
                    if entries.isEmpty {
                        Text("Add habits on the Components tab first.")
                            .foregroundStyle(.secondary)
                    } else {
                        habitSources(entries)
                    }
                }
            } header: {
                SectionToggleHeader(title: "Habits", count: entries.count, isExpanded: $showsHabits)
            }

            Section {
                if showsTexts {
                    if plainTexts.isEmpty {
                        Text("Add texts on the Components tab first.")
                            .foregroundStyle(.secondary)
                    } else {
                        textSources(plainTexts)
                    }
                }
            } header: {
                SectionToggleHeader(title: "Text", count: plainTexts.count, isExpanded: $showsTexts)
            }

            Section {
                if showsIntelligent {
                    if intelligentTexts.isEmpty && onlineEntries.isEmpty {
                        Text("Add a date, the weather, GitHub or Duolingo on the Components tab first.")
                            .foregroundStyle(.secondary)
                    } else {
                        if !intelligentTexts.isEmpty { textSources(intelligentTexts) }
                        if !onlineEntries.isEmpty { habitSources(onlineEntries) }
                    }
                }
            } header: {
                SectionToggleHeader(title: "Intelligent Components", count: intelligentTexts.count + onlineEntries.count, isExpanded: $showsIntelligent)
            } footer: {
                Text("Touch and hold a component, then drag it onto the widget. Each can be added more than once.")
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
                WidgetFrame(family: design.size, margin: design.margin, backgroundHex: design.backgroundHex) { canvas }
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
        // Margin "None" zooms the grid; text zooms with it (canvas and components below).
        .environment(\.widgetTextScale, WidgetMetrics.textScale(for: design.margin, family: design.size))
        .environment(\.checkmarkColor, design.checkmarkColor)
        .navigationTitle(design.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Widget settings", systemImage: "gearshape") {
                    isShowingSettings = true
                }
            }
        }
        // Keyboard: swipe down on the form, or press Return, to close it.
        .scrollDismissesKeyboard(.interactively)
        .sheet(isPresented: $isShowingSettings) {
            WidgetSettingsSheet(design: $design)
        }
        .onChange(of: design) { _, newValue in
            onChange(newValue)
        }
    }

    // MARK: - Canvas

    private var canvas: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                WidgetGuidesOverlay(size: design.size)

                if let hoverArea {
                    let frame = WidgetGridLayout.frame(of: hoverArea, in: proxy.size, grid: design.size)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(canPlace(hoverArea) ? AnyShapeStyle(.tint.opacity(0.3)) : AnyShapeStyle(Color.red.opacity(0.3)))
                        .frame(width: frame.width, height: frame.height)
                        .offset(x: frame.minX, y: frame.minY)
                        .allowsHitTesting(false)
                }

                let misplaced = WidgetGridLayout.misplacedTiles(in: design.tiles, components: components, grid: design.size)
                ForEach(design.tiles) { tile in
                    if let tileArea = WidgetGridLayout.area(of: tile, in: components) {
                        let frame = WidgetGridLayout.frame(of: tileArea, in: proxy.size, grid: design.size)
                        ComponentTileView(id: tile.componentID, components: components, showsOutline: true)
                            // Grew after it was placed: sticks out or overlaps. Move it or make it smaller.
                            .overlay {
                                if misplaced.contains(tile.id) {
                                    Rectangle()
                                        .fill(Color.red.opacity(0.25))
                                        .overlay(Rectangle().stroke(Color.red, lineWidth: 2))
                                        .allowsHitTesting(false)
                                }
                            }
                            .frame(width: frame.width, height: frame.height)
                            .contentShape(.rect)
                            .opacity(dragging == .tile(tile.id) ? 0.3 : 1)
                            // UIKit drag, so the bin hides however the drag ends.
                            .overlay {
                                TileDragHandle(
                                    begin: { startDrag(.tile(tile.id)) },
                                    end: { dragEnded(.tile(tile.id)) },
                                    preview: inWidgetEnvironment(
                                        ComponentTileView(id: tile.componentID, components: components)
                                            .frame(width: frame.width, height: frame.height)
                                    )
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

    /// One grid cell of this widget on the home screen (depends on its margin).
    private var cellSize: CGSize {
        let standard = WidgetMetrics.cellSize(widgetSize: WidgetMetrics.mediumSize())
        let zoom = WidgetMetrics.textScale(for: design.margin, family: design.size)
        return CGSize(width: standard.width * zoom, height: standard.height * zoom)
    }

    /// The tile as it will look on the widget.
    private func dragPreview(width: Int, height: Int, @ViewBuilder content: () -> some View) -> some View {
        inWidgetEnvironment(
            content()
                .frame(width: CGFloat(width) * cellSize.width, height: CGFloat(height) * cellSize.height)
        )
    }

    /// UIKit draws drag previews outside this view, so they don't inherit its environment:
    /// without this, weather and calendar tiles have no data and text isn't zoomed.
    private func inWidgetEnvironment(_ content: some View) -> some View {
        content
            .environment(\.widgetComponents, components)
            .environment(\.widgetTextScale, WidgetMetrics.textScale(for: design.margin, family: design.size))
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

    /// Size in cells of what is being dragged.
    private var draggedSize: (width: Int, height: Int)? {
        switch dragging {
        case .component(let id): components.size(of: id)
        case .tile(let id): design.tiles.first { $0.id == id }.flatMap { components.size(of: $0.componentID) }
        case nil: nil
        }
    }

    /// The cells the dragged item would cover with its top-left corner in the cell under `point`.
    private func draggedArea(at point: CGPoint, in size: CGSize) -> WidgetGridLayout.Area? {
        guard let dragged = draggedSize else { return nil }
        let cell = WidgetGridLayout.cell(at: point, in: size, grid: design.size)
        return .init(column: cell.column, row: cell.row, width: dragged.width, height: dragged.height)
    }

    private func canPlace(_ area: WidgetGridLayout.Area) -> Bool {
        var ignored: UUID?
        if case .tile(let id) = dragging { ignored = id }
        let occupied = WidgetGridLayout.areas(of: design.tiles, components: components, ignoring: ignored)
        return WidgetGridLayout.canPlace(area, avoiding: occupied, grid: design.size)
    }

    private func place(_ area: WidgetGridLayout.Area) {
        switch dragging {
        case .component(let componentID):
            design.tiles.append(WidgetTile(componentID: componentID, column: area.column, row: area.row))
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
            FontStyleDropdown(selection: $design.font)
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

/// A component below the canvas, at its size in the widget, with its name underneath.
private struct ComponentSourceItem<Tile: View>: View {
    let name: String
    let width: Int
    let height: Int
    /// A grid cell of the widget being edited, so the tile shows at its home screen size.
    let cellSize: CGSize
    /// Fits on the widget being edited; otherwise greyed out.
    var fits = true
    @ViewBuilder var tile: Tile

    var body: some View {
        let size = CGSize(width: CGFloat(width) * cellSize.width, height: CGFloat(height) * cellSize.height)
        VStack(spacing: 4) {
            tile
                .frame(width: size.width, height: size.height)
            Text(name)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: max(size.width, 60))
        }
        .opacity(fits ? 1 : 0.35)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(width) by \(height)")
        .accessibilityHint(fits ? "Drag onto the widget" : "Too large for this widget")
    }
}

/// Name, size, background and margin of a widget (the gear button in the editor).
private struct WidgetSettingsSheet: View {
    @Binding var design: WidgetDesign
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Name", text: $name)
                        .submitLabel(.done)
                }

                Section {
                    LabeledContent("Size", value: "\(design.size.displayName) (\(design.size.iconGrid))")
                } footer: {
                    Text("The size is chosen when a widget is added.")
                }

                Section {
                    ColorWithDefault(title: "Color", hex: $design.backgroundHex, defaultColor: Color(.systemBackground))
                } header: {
                    Text("Background")
                } footer: {
                    Text("Default: white, or black in dark mode.")
                }

                Section {
                    ColorWithDefault(title: "Color", hex: $design.checkmarkHex, defaultColor: .green)
                } header: {
                    Text("Done checkmark")
                } footer: {
                    Text("The circle with the check on done habits. Default: green.")
                }

                Section {
                    Picker("Margin", selection: $design.margin) {
                        ForEach(WidgetMargin.allCases) { margin in
                            Text(margin.displayName).tag(margin)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Margin")
                } footer: {
                    Text("None zooms the whole grid evenly until it reaches the widget's left and right edges, which makes everything on it larger.")
                }
            }
            .navigationTitle("Widget settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { name = design.name }
            .onChange(of: name) { _, newValue in
                // An empty name is not saved; the last non-empty one stays.
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { design.name = trimmed }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Lays out its children left to right and wraps to a new line when the row is full.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, maxWidth: proposal.width ?? .infinity)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, maxWidth: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, maxWidth: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > maxWidth, !current.indices.isEmpty {
                rows.append(current)
                current = Row()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}
