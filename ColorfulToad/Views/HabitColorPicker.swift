import SwiftUI

/// A grid of color swatches. Used instead of a menu `Picker`, because menus
/// render SF Symbols as monochrome and every color dot would show up grey.
struct HabitColorPicker: View {
    @Binding var selection: HabitColor

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
            ForEach(HabitColor.allCases) { option in
                Circle()
                    .fill(option.color)
                    .frame(width: 36, height: 36)
                    .overlay {
                        if option == selection {
                            Image(systemName: "checkmark")
                                .font(.headline)
                                .foregroundStyle(.white)
                        }
                    }
                    .contentShape(.circle)
                    .onTapGesture { selection = option }
                    .accessibilityLabel(option.displayName)
                    .accessibilityAddTraits(option == selection ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    @Previewable @State var color: HabitColor = .blue
    Form {
        HabitColorPicker(selection: $color)
    }
}
