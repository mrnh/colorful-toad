import SwiftUI

/// "Font" row with a dropdown that shows each style in its own font.
struct FontStyleDropdown: View {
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
