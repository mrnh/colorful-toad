import SwiftUI
import UIKit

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
    @State private var design: WidgetDesign
    let onChange: (WidgetDesign) -> Void

    init(design: WidgetDesign, onChange: @escaping (WidgetDesign) -> Void) {
        _design = State(initialValue: design)
        self.onChange = onChange
    }

    var body: some View {
        Form {
            Section {
                WidgetCard(design: design, interaction: .action { toggle in
                    if let index = design.toggles.firstIndex(where: { $0.id == toggle.id }) {
                        design.toggles[index].isOn.toggle()
                    }
                }, showsGuides: true)
                .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
                .listRowBackground(Color.clear)
            } footer: {
                Text("Tap a toggle to try it.")
            }

            Section("Name") {
                TextField("Name", text: $design.name)
                    .submitLabel(.done)
            }

            Section("Text") {
                TextField("Text (optional)", text: $design.text)
                    .submitLabel(.done)
                // Each option is written in its own style, so the choice shows what you get.
                ForEach(WidgetFontStyle.allCases) { style in
                    Button {
                        design.font = style
                    } label: {
                        HStack {
                            Text(style.displayName)
                                .font(style.font(size: 17))
                                .foregroundStyle(.primary)
                            Spacer()
                            if design.font == style {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                                    .fontWeight(.semibold)
                            }
                        }
                        .contentShape(.rect)
                    }
                    .accessibilityAddTraits(design.font == style ? .isSelected : [])
                }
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
        .navigationTitle("Edit widget")
        .navigationBarTitleDisplayMode(.inline)
        // Keyboard: swipe down on the form, or tap Done above the keys, to close it.
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { dismissKeyboard() }
            }
        }
        .onChange(of: design) { _, newValue in
            onChange(newValue)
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

/// Closes the keyboard, whichever text field has focus.
@MainActor
private func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
