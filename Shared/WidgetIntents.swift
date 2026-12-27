import AppIntents
import WidgetKit

/// A design as App Intents sees it: what the user picks under "Edit Widget" on the home screen.
struct WidgetDesignEntity: AppEntity {
    let id: UUID
    let name: String
    /// Shown after the name, so the right size can be picked: "(2x2)".
    var size: WidgetSize = .medium

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Widget"
    static var defaultQuery = WidgetDesignQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name) (\(size.iconGrid))")
    }

    init(id: UUID, name: String, size: WidgetSize = .medium) {
        self.id = id
        self.name = name
        self.size = size
    }

    init(_ design: WidgetDesign) {
        self.init(id: design.id, name: design.name, size: design.size)
    }
}

struct WidgetDesignQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [WidgetDesignEntity] {
        WidgetDesignStorage.load()
            .filter { identifiers.contains($0.id) }
            .map(WidgetDesignEntity.init)
    }

    func suggestedEntities() async throws -> [WidgetDesignEntity] {
        WidgetDesignStorage.load().map(WidgetDesignEntity.init)
    }
}

/// Configuration of the home screen widget: which design it shows.
struct SelectWidgetDesignIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Choose widget"
    static var description = IntentDescription("Pick one of the widgets you designed in Colorful Toad.")

    @Parameter(title: "Widget")
    var design: WidgetDesignEntity?

    init() {}

    init(design: WidgetDesignEntity?) {
        self.design = design
    }
}

/// Runs when a toggle is tapped on the home screen. WidgetKit reloads the widget afterwards.
struct FlipToggleIntent: AppIntent {
    static var title: LocalizedStringResource = "Flip toggle"
    static var isDiscoverable = false

    @Parameter(title: "Widget ID")
    var designID: String

    @Parameter(title: "Toggle ID")
    var toggleID: String

    init() {}

    init(designID: UUID, toggleID: UUID) {
        self.designID = designID.uuidString
        self.toggleID = toggleID.uuidString
    }

    func perform() async throws -> some IntentResult {
        if let design = UUID(uuidString: designID), let toggle = UUID(uuidString: toggleID) {
            try WidgetDesignStorage.flipToggle(designID: design, toggleID: toggle)
        }
        return .result()
    }
}

/// Remembers that a habit was just tapped on the home screen, so the reload that follows shows
/// the new status right away instead of waiting for weather, GitHub or Duolingo.
enum WidgetTap {
    private static let key = "lastWidgetTap"
    /// A reload this soon after a tap was caused by it.
    static let window: TimeInterval = 10
    /// When outdated online data is fetched after a tap (WidgetKit's minimum is about 5 minutes).
    static let catchUpDelay: TimeInterval = 5 * 60

    static func record(at date: Date = .now, in defaults: UserDefaults? = WidgetMetrics.sharedDefaults) {
        defaults?.set(date.timeIntervalSince1970, forKey: key)
    }

    static func isRecent(at date: Date = .now, in defaults: UserDefaults? = WidgetMetrics.sharedDefaults) -> Bool {
        let last = defaults?.double(forKey: key) ?? 0
        let elapsed = date.timeIntervalSince1970 - last
        return elapsed >= 0 && elapsed < window
    }
}

/// Runs when a habit is tapped on the home screen: open → done, done → open.
/// The status is shared by every widget that shows the habit. WidgetKit reloads afterwards.
struct ToggleHabitIntent: AppIntent {
    static var title: LocalizedStringResource = "Mark habit done"
    static var isDiscoverable = false

    @Parameter(title: "Habit ID")
    var habitID: String

    init() {}

    init(habitID: UUID) {
        self.habitID = habitID.uuidString
    }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: habitID),
           let habit = HabitSnapshotStorage.load().first(where: { $0.id == id }) {
            if let username = habit.githubUsername, habit.isGitHub {
                // GitHub decides; a tap only checks again.
                await GitHubUpdater.checkNow(username)
            } else if let username = habit.duolingoUsername, habit.isDuolingo {
                // Duolingo decides; a tap only checks again.
                await DuolingoUpdater.checkNow(username)
            } else {
                try HabitStatusStorage.toggle(habit)
            }
            // Last, because an online check above can take longer than the window.
            WidgetTap.record()
        }
        return .result()
    }
}
