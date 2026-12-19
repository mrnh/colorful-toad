import SwiftUI
import WidgetKit

/// Static content: the widget never changes, so one entry and no refreshes.
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ToadEntry { ToadEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (ToadEntry) -> Void) {
        completion(ToadEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ToadEntry>) -> Void) {
        completion(Timeline(entries: [ToadEntry(date: .now)], policy: .never))
    }
}

struct ToadEntry: TimelineEntry {
    let date: Date
}

struct ColorfulToadWidgetView: View {
    var body: some View {
        HStack(spacing: 16) {
            Image("Frog")
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)
            Text("Colorful Toad")
                .font(.title2.bold())
                .foregroundStyle(.black)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .containerBackground(.white, for: .widget)
    }
}

struct ColorfulToadWidget: Widget {
    let kind = "ColorfulToadWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { _ in
            ColorfulToadWidgetView()
        }
        .configurationDisplayName("Colorful Toad")
        .description("The Colorful Toad.")
        .supportedFamilies([.systemMedium])
    }
}

@main
struct ColorfulToadWidgetBundle: WidgetBundle {
    var body: some Widget {
        ColorfulToadWidget()
    }
}

#Preview(as: .systemMedium) {
    ColorfulToadWidget()
} timeline: {
    ToadEntry(date: .now)
}
