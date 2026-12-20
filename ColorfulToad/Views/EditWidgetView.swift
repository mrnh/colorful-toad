import SwiftUI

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

    var body: some View {
        Form {
            if Self.showsDetailSettings {
                detailSettings
            }
        }
        // The preview stays pinned under the title bar; the settings scroll underneath.
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 4) {
                WidgetCard(design: design, interaction: .action { toggle in
                    if let index = design.toggles.firstIndex(where: { $0.id == toggle.id }) {
                        design.toggles[index].isOn.toggle()
                    }
                }, showsGuides: true)
                Text("Tap a toggle to try it.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.bar)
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
