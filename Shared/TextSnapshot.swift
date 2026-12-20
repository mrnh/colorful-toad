import Foundation
import SwiftUI

/// Horizontal alignment of a text component.
enum TextAlignmentOption: String, Codable, CaseIterable, Identifiable, Sendable {
    case leading, center, trailing

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .leading: "Left"
        case .center: "Center"
        case .trailing: "Right"
        }
    }

    var systemImage: String {
        switch self {
        case .leading: "text.alignleft"
        case .center: "text.aligncenter"
        case .trailing: "text.alignright"
        }
    }

    var textAlignment: TextAlignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }

    var frameAlignment: Alignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }
}

/// What a widget needs to know about a text component. Written by the app to the App Group
/// next to the habit snapshots; tiles refer to it by `id`.
struct TextSnapshot: Codable, Identifiable, Hashable, Sendable {
    static let textSizeRange: ClosedRange<Double> = 8...48
    static let defaultTextSize: Double = 17

    var id: UUID
    /// Shown in lists only.
    var name: String
    /// Shown in the widget.
    var text: String
    var width: Int
    var height: Int
    var font: WidgetFontStyle
    var textSize: Double
    /// "#RRGGBB", or empty for the system text color (black, or white in dark mode).
    var colorHex: String
    var isBold: Bool
    var isItalic: Bool
    var alignment: TextAlignmentOption
}

enum TextSnapshotStorage {
    static let fileName = "texts.json"

    static var defaultURL: URL {
        WidgetDesignStorage.defaultURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    static func load(from url: URL = defaultURL) -> [TextSnapshot] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([TextSnapshot].self, from: data)) ?? []
    }

    static func save(_ texts: [TextSnapshot], to url: URL = defaultURL) throws {
        try JSONEncoder().encode(texts).write(to: url, options: .atomic)
    }
}

/// A text component as drawn in a widget tile: styled, aligned, cut off with "…" when too long.
struct TextTileView: View {
    let text: TextSnapshot
    /// Dashed container outline (editor only).
    var showsOutline = false

    var body: some View {
        Text(text.text)
            .font(text.font.font(size: text.textSize))
            .bold(text.isBold)
            .italic(text.isItalic)
            .foregroundStyle(text.colorHex.isEmpty ? Color.primary : HexColor.color(from: text.colorHex))
            .multilineTextAlignment(text.alignment.textAlignment)
            .truncationMode(.tail)
            .padding(2)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: text.alignment.frameAlignment)
            .clipped()
            .overlay {
                if showsOutline {
                    Rectangle()
                        .stroke(Color.gray.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        .accessibilityHidden(true)
                }
            }
    }
}

/// Everything widget tiles can show, by id: habits and text components.
struct WidgetComponents: Equatable, Sendable {
    var habits: [UUID: HabitSnapshot] = [:]
    var texts: [UUID: TextSnapshot] = [:]
    /// When each habit was last marked done.
    var lastDone: [UUID: Date] = [:]
    /// The moment the status is shown for (a widget timeline entry's date, or now in the app).
    var date: Date = .now

    /// Whether the habit `id` is done at `date`. Texts have no status.
    func isDone(_ id: UUID) -> Bool {
        habits[id]?.isDone(lastDone: lastDone[id], at: date) ?? false
    }

    /// The tile size in grid cells, or `nil` if the component was deleted.
    func size(of id: UUID) -> (width: Int, height: Int)? {
        if let habit = habits[id] { return (habit.width, habit.height) }
        if let text = texts[id] { return (text.width, text.height) }
        return nil
    }

    func contains(_ id: UUID) -> Bool { size(of: id) != nil }

    /// What the app last saved to the App Group (used by the widget extension).
    static func loadSaved(at date: Date = .now) -> WidgetComponents {
        WidgetComponents(
            habits: HabitSnapshotStorage.load().byID, texts: TextSnapshotStorage.load().byID,
            lastDone: HabitStatusStorage.load(), date: date
        )
    }

    /// The upcoming status resets of the given habits, earliest first, without duplicates.
    func upcomingResets(of ids: [UUID], after date: Date, limit: Int) -> [Date] {
        let resets = Set(ids.compactMap { habits[$0]?.nextReset(after: date) })
        return Array(resets.sorted().prefix(limit))
    }
}

extension [TextSnapshot] {
    var byID: [UUID: TextSnapshot] {
        Dictionary(map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }
}

/// One placed component, drawn the right way for its kind.
struct ComponentTileView: View {
    let id: UUID
    let components: WidgetComponents
    var showsOutline = false

    var body: some View {
        if let habit = components.habits[id] {
            HabitTileView(habit: habit, showsOutline: showsOutline, isDone: components.isDone(id))
        } else if let text = components.texts[id] {
            TextTileView(text: text, showsOutline: showsOutline)
        }
    }
}

private struct WidgetComponentsKey: EnvironmentKey {
    static let defaultValue = WidgetComponents()
}

extension EnvironmentValues {
    /// The habits and text components that widget tiles can show.
    var widgetComponents: WidgetComponents {
        get { self[WidgetComponentsKey.self] }
        set { self[WidgetComponentsKey.self] = newValue }
    }
}
