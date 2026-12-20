import SwiftUI

extension View {
    /// Large, left-aligned screen title with the frog in front of it, on the toolbar row.
    /// `navigationTitle` is still set so back buttons and VoiceOver use the name.
    @ViewBuilder
    func frogTitle(_ title: String) -> some View {
        if #available(iOS 26.0, *) {
            self.navigationTitle(title)
                .toolbarTitleDisplayMode(.inline)
                .toolbar(removing: .title)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { FrogTitleLabel(title: title) }
                        .sharedBackgroundVisibility(.hidden)
                }
        } else if #available(iOS 18.0, *) {
            self.navigationTitle(title)
                .toolbarTitleDisplayMode(.inline)
                .toolbar(removing: .title)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { FrogTitleLabel(title: title) }
                }
        } else {
            // iOS 17 can't hide the system title; fall back to the plain large title.
            self.navigationTitle(title)
                .toolbarTitleDisplayMode(.inlineLarge)
        }
    }
}

private struct FrogTitleLabel: View {
    let title: String

    var body: some View {
        HStack(spacing: 10) {
            Image("Frog")
                // Toolbars tint images as templates; keep the frog's own colors.
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 37, height: 28)
                .accessibilityHidden(true)
            Text(title)
                .font(.title2.bold())
                .lineLimit(1)
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
