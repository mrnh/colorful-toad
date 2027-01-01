import SwiftData
import SwiftUI

/// The Components tab: everything that can be placed on widgets, in one list with a section
/// per kind (Habits, Text). Deleting (with confirmation), reordering and duplicating are only
/// available after tapping Edit.
struct ComponentsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ListEntry.sortIndex) private var allEntries: [ListEntry]
    @Query(sort: \TextComponent.sortIndex) private var texts: [TextComponent]
    @Environment(\.widgetComponents) private var components
    @Environment(HabitStatusModel.self) private var habitStatus
    @Environment(GitHubModel.self) private var github
    @Environment(DuolingoModel.self) private var duolingo

    @State private var isAddingEntry = false
    /// GitHub or Duolingo component being added.
    @State private var addingOnline: OnlineService?
    @State private var isAddingCalendar = false
    @State private var isAddingNews = false
    @State private var isAddingText = false
    @State private var isAddingDate = false
    @State private var isAddingWeather = false
    @State private var entryBeingEdited: ListEntry?
    @State private var textBeingEdited: TextComponent?
    @State private var pendingDeletion: PendingDeletion?
    @State private var editMode: EditMode = .inactive
    /// Collapsible sections, expanded by default.
    @State private var showsHabits = true
    @State private var showsTexts = true
    @State private var showsIntelligent = true

    private enum PendingDeletion {
        case habit(ListEntry)
        case text(TextComponent)

        var name: String {
            switch self {
            case .habit(let entry): entry.title
            case .text(let text): text.name
            }
        }
    }

    private var isEditing: Bool { editMode.isEditing }
    private var isEmpty: Bool { allEntries.isEmpty && texts.isEmpty }
    /// Normal habits; GitHub and Duolingo components are listed under Intelligent Components.
    private var entries: [ListEntry] { allEntries.filter { !$0.isOnline } }
    private var onlineEntries: [ListEntry] { allEntries.filter(\.isOnline) }
    /// Plain texts go to the Text section, date texts (and later other kinds) to Intelligent Components.
    private var plainTexts: [TextComponent] { texts.filter { $0.kind == .text } }
    private var intelligentTexts: [TextComponent] { texts.filter { $0.kind.isIntelligent } }

    var body: some View {
        NavigationStack {
            List {
                // Every section stays visible, so its + is always there.
                Section {
                    if showsHabits && entries.isEmpty {
                        emptyHint("No habits yet.")
                    }
                    if showsHabits {
                        ForEach(entries) { entry in
                            habitRow(entry)
                        }
                        // Delete and reorder only in edit mode: no swipe-to-delete, no long-press drag.
                        .onDelete(perform: isEditing ? askToDeleteHabit : nil)
                        .onMove(perform: isEditing ? moveHabits : nil)
                    }
                } header: {
                    SectionToggleHeader(title: "Habits", count: entries.count, isExpanded: $showsHabits) {
                        addButton("Add Habit") { isAddingEntry = true }
                    }
                }

                Section {
                    if showsTexts && plainTexts.isEmpty {
                        emptyHint("No texts yet.")
                    }
                    if showsTexts {
                        ForEach(plainTexts) { text in
                            textRow(text)
                        }
                        .onDelete(perform: isEditing ? askToDeleteText : nil)
                        .onMove(perform: isEditing ? moveTexts : nil)
                    }
                } header: {
                    SectionToggleHeader(title: "Text", count: plainTexts.count, isExpanded: $showsTexts) {
                        addButton("Add Text") { isAddingText = true }
                    }
                }

                // Components whose content comes from the phone: date and weather.
                Section {
                    if showsIntelligent && intelligentTexts.isEmpty && onlineEntries.isEmpty {
                        emptyHint("No intelligent components yet.")
                    }
                    if showsIntelligent {
                        ForEach(intelligentTexts) { text in
                            textRow(text)
                        }
                        .onDelete(perform: isEditing ? askToDeleteIntelligent : nil)
                        .onMove(perform: isEditing ? moveIntelligent : nil)
                        ForEach(onlineEntries) { entry in
                            habitRow(entry)
                        }
                        .onDelete(perform: isEditing ? askToDeleteOnline : nil)
                        .onMove(perform: isEditing ? moveOnline : nil)
                    }
                } header: {
                    SectionToggleHeader(title: "Intelligent Components", count: intelligentTexts.count + onlineEntries.count, isExpanded: $showsIntelligent) {
                        // Two kinds here, so + asks which one.
                        Menu {
                            Button("Date", systemImage: "calendar") { isAddingDate = true }
                            Button("Weather", systemImage: "cloud.sun") { isAddingWeather = true }
                            Button("Calendar", systemImage: "calendar.day.timeline.left") { isAddingCalendar = true }
                            Button("News", systemImage: "newspaper") { isAddingNews = true }
                            Button("GitHub", systemImage: "chevron.left.forwardslash.chevron.right") { addingOnline = .github }
                            Button("Duolingo", systemImage: "bird") { addingOnline = .duolingo }
                        } label: {
                            addLabel("Add Intelligent Component")
                        }
                    }
                }
            }
            .environment(\.editMode, $editMode)
            .frogTitle("Components")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !isEmpty || isEditing {
                        Button(isEditing ? "Done" : "Edit") {
                            withAnimation { editMode = isEditing ? .inactive : .active }
                        }
                        .fontWeight(isEditing ? .semibold : .regular)
                    }
                }
            }
            .sheet(isPresented: $isAddingEntry) {
                EntryEditorView(entry: nil, nextSortIndex: EntryOrdering.nextSortIndex(after: entries))
            }
            .sheet(isPresented: $isAddingCalendar) {
                TextEditorView(component: nil, kind: .calendar, nextSortIndex: EntryOrdering.nextSortIndex(after: intelligentTexts))
            }
            .sheet(isPresented: $isAddingNews) {
                TextEditorView(component: nil, kind: .news, nextSortIndex: EntryOrdering.nextSortIndex(after: intelligentTexts))
            }
            .sheet(item: $addingOnline) { service in
                EntryEditorView(entry: nil, service: service, nextSortIndex: EntryOrdering.nextSortIndex(after: onlineEntries))
            }
            .sheet(item: $entryBeingEdited) { entry in
                EntryEditorView(entry: entry, nextSortIndex: entry.sortIndex)
            }
            .sheet(isPresented: $isAddingText) {
                TextEditorView(component: nil, kind: .text, nextSortIndex: EntryOrdering.nextSortIndex(after: plainTexts))
            }
            .sheet(isPresented: $isAddingDate) {
                TextEditorView(component: nil, kind: .date, nextSortIndex: EntryOrdering.nextSortIndex(after: intelligentTexts))
            }
            .sheet(isPresented: $isAddingWeather) {
                TextEditorView(component: nil, kind: .weather, nextSortIndex: EntryOrdering.nextSortIndex(after: intelligentTexts))
            }
            .sheet(item: $textBeingEdited) { text in
                TextEditorView(component: text, kind: text.kind, nextSortIndex: text.sortIndex)
            }
            .alert(
                "Delete “\(pendingDeletion?.name ?? "")”?",
                isPresented: Binding(
                    get: { pendingDeletion != nil },
                    set: { if !$0 { pendingDeletion = nil } }
                )
            ) {
                Button("Delete", role: .destructive) {
                    switch pendingDeletion {
                    case .habit(let entry): modelContext.delete(entry)
                    case .text(let text): modelContext.delete(text)
                    case nil: break
                    }
                    // Write now: autosave can lose the change if the app is closed right after.
                    try? modelContext.save()
                    pendingDeletion = nil
                }
                Button("Cancel", role: .cancel) {
                    pendingDeletion = nil
                }
            } message: {
                Text("This can't be undone. It is also removed from every widget.")
            }
        }
    }

    // MARK: - Rows

    private func habitRow(_ entry: ListEntry) -> some View {
        Button {
            entryBeingEdited = entry
        } label: {
            HStack(spacing: 12) {
                EntryBadge(
                    iconName: entry.iconName, shape: entry.shape, color: HexColor.color(from: entry.colorHex),
                    isDone: components.isDone(entry.habitID), iconColor: HexColor.color(from: entry.iconColorHex),
                    cornerRadius: entry.cornerRadius
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.title)
                        .foregroundStyle(.primary)
                    if let subtitle = onlineSubtitle(entry) {
                        // When GitHub or Duolingo was last asked, and whether it answered.
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                statusFlag(entry)
                if isEditing {
                    duplicateButton(name: entry.title) { duplicateHabit(entry) }
                } else {
                    sizeLabel(width: entry.containerWidth, height: entry.containerHeight)
                }
            }
        }
        .tint(.primary)
    }

    private func textRow(_ text: TextComponent) -> some View {
        Button {
            textBeingEdited = text
        } label: {
            HStack(spacing: 12) {
                TextComponentIcon(text: text.snapshot)
                VStack(alignment: .leading, spacing: 2) {
                    Text(text.name)
                        .foregroundStyle(.primary)
                    Text(rowSubtitle(text))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if isEditing {
                    duplicateButton(name: text.name) { duplicateText(text) }
                } else {
                    sizeLabel(width: text.size.width, height: text.size.height)
                }
            }
        }
        .tint(.primary)
    }

    /// The text itself, or for a date component today's date as the widget shows it.
    private func rowSubtitle(_ text: TextComponent) -> String {
        switch text.kind {
        case .text:
            return text.text.isEmpty ? "No text" : text.text
        case .date:
            return text.snapshot.style(at: components.date).text
        case .calendar:
            guard components.hasCalendarAccess else { return CalendarText.noAccess }
            let lines = CalendarText.summaryLines(components.events, options: text.calendar, at: components.date)
            return lines.joined(separator: " · ")
        case .weather:
            let options = text.weather
            let reading = components.weather[options.location.key]?.reading(for: options.timeframe, at: components.date)
            return "\(options.location.displayName) · \(options.timeframe.displayName) · \(WeatherText.text(reading, format: options.format))"
        case .news:
            let titles = components.news.headlines.prefix(text.news.count).map(\.title)
            return titles.isEmpty ? NewsTileContent.placeholder : titles.joined(separator: " · ")
        }
    }

    /// The + at the right of a section title.
    private func addButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { addLabel(title) }
    }

    private func addLabel(_ title: String) -> some View {
        Image(systemName: "plus")
            .font(.body.weight(.semibold))
            .frame(minWidth: 32, minHeight: 32)
            .contentShape(.rect)
            .accessibilityLabel(title)
    }

    private func emptyHint(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(.secondary)
    }

    /// A pill with the habit's status ("Open" gray, "Done" green); tapping it switches.
    private func statusFlag(_ entry: ListEntry) -> some View {
        let isDone = components.isDone(entry.habitID)
        return Button {
            switch entry.onlineService {
            // GitHub or Duolingo decides; a tap only checks again.
            case .github:
                Task { await github.refresh([entry.githubUsername], force: true) }
            case .duolingo:
                Task { await duolingo.refresh([entry.duolingoUsername], force: true) }
            case nil:
                habitStatus.toggle(entry.snapshot, now: .now)
            }
        } label: {
            Text(isDone ? "Done" : "Open")
                .font(.caption.weight(.semibold))
                .foregroundStyle(isDone ? Color.white : Color.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(isDone ? Color.green : Color.secondary.opacity(0.2), in: .capsule)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Status of \(entry.title)")
        .accessibilityValue(isDone ? "Done" : "Open")
        .accessibilityHint(entry.onlineService.map { "Checks \($0.name) again" } ?? "Switches between open and done")
    }

    /// "@user · 🔥 5 · Checked 14:32" for GitHub and Duolingo, "🔥 5" for normal habits.
    private func onlineSubtitle(_ entry: ListEntry) -> String? {
        switch entry.onlineService {
        case .github:
            let status = github.status(for: entry.githubUsername)
            let streak = status.map { "🔥 \($0.streak(at: components.date)) · " } ?? ""
            return "@\(entry.githubUsername) · \(streak)\(GitHubCheckText.text(status))"
        case .duolingo:
            let status = duolingo.status(for: entry.duolingoUsername)
            let streak = status.map { "🔥 \($0.currentStreak(at: components.date)) · " } ?? ""
            return "@\(entry.duolingoUsername) · \(streak)\(GitHubCheckText.text(status))"
        case nil:
            return "🔥 \(habitStatus.streak(entry.snapshot, at: components.date))"
        }
    }

    /// "2×1" at the far right of a row (hidden in edit mode).
    private func sizeLabel(width: Int, height: Int) -> some View {
        Text("\(width)×\(height)")
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
            .frame(minWidth: 28, alignment: .trailing)
    }

    private func duplicateButton(name: String, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation { action() }
        } label: {
            Image(systemName: "plus.square.on.square")
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Duplicate \(name)")
    }

    // MARK: - Actions

    private func askToDeleteHabit(at offsets: IndexSet) {
        // Ask first; the alert does the deleting.
        if let index = offsets.first { pendingDeletion = .habit(entries[index]) }
    }

    private func askToDeleteOnline(at offsets: IndexSet) {
        if let index = offsets.first { pendingDeletion = .habit(onlineEntries[index]) }
    }

    private func moveOnline(from source: IndexSet, to destination: Int) {
        EntryOrdering.move(onlineEntries, fromOffsets: source, toOffset: destination)
        try? modelContext.save()
    }

    private func askToDeleteText(at offsets: IndexSet) {
        if let index = offsets.first { pendingDeletion = .text(plainTexts[index]) }
    }

    private func askToDeleteIntelligent(at offsets: IndexSet) {
        if let index = offsets.first { pendingDeletion = .text(intelligentTexts[index]) }
    }

    private func duplicateHabit(_ entry: ListEntry) {
        modelContext.insert(EntryOrdering.makeDuplicate(of: entry, in: entry.isOnline ? onlineEntries : entries))
        try? modelContext.save()
    }

    private func duplicateText(_ text: TextComponent) {
        modelContext.insert(EntryOrdering.makeDuplicate(of: text, in: text.kind == .text ? plainTexts : intelligentTexts))
        try? modelContext.save()
    }

    private func moveHabits(from source: IndexSet, to destination: Int) {
        EntryOrdering.move(entries, fromOffsets: source, toOffset: destination)
        try? modelContext.save()
    }

    private func moveTexts(from source: IndexSet, to destination: Int) {
        EntryOrdering.move(plainTexts, fromOffsets: source, toOffset: destination)
        try? modelContext.save()
    }

    private func moveIntelligent(from source: IndexSet, to destination: Int) {
        EntryOrdering.move(intelligentTexts, fromOffsets: source, toOffset: destination)
        try? modelContext.save()
    }
}

/// Section title that collapses or expands its section; shows how many items are hidden.
struct SectionToggleHeader<Accessory: View>: View {
    let title: String
    let count: Int
    @Binding var isExpanded: Bool
    /// Shown at the far right, outside the collapse button (e.g. a + to add an item).
    @ViewBuilder var accessory: Accessory

    var body: some View {
        HStack(spacing: 8) {
            toggle
            accessory
                .buttonStyle(.borderless)
                .textCase(nil)
        }
    }

    private var toggle: some View {
        Button {
            withAnimation { isExpanded.toggle() }
        } label: {
            HStack {
                Text(title)
                if !isExpanded {
                    Text("\(count)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed, \(count) items")
        .accessibilityHint(isExpanded ? "Hides this section's items" : "Shows this section's items")
    }
}

/// "Aa" in the text's font, style and color, at the size of a habit badge.
struct TextComponentIcon: View {
    let text: TextSnapshot
    var size: CGFloat = 36

    var body: some View {
        Text("Aa")
            .font(text.font.font(size: size * 0.5, bold: text.isBold, light: text.isLight))
            .italic(text.isItalic)
            .foregroundStyle(text.colorHex.isEmpty ? Color.primary : HexColor.color(from: text.colorHex))
            .frame(width: size, height: size)
            .background(Color.secondary.opacity(0.12), in: .rect(cornerRadius: size * 0.25))
            .accessibilityHidden(true)
    }
}

#Preview("With components") {
    let container = try! ModelContainer(
        for: ListEntry.self, TextComponent.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let samples: [(String, String, EntryShape, String)] = [
        ("Drink water", "drop.fill", .circle, "#0A84FF"),
        ("Read", "book.fill", .hexagon, "#FF9F0A"),
    ]
    for (index, sample) in samples.enumerated() {
        container.mainContext.insert(ListEntry(title: sample.0, sortIndex: index, iconName: sample.1, shape: sample.2, colorHex: sample.3))
    }
    container.mainContext.insert(TextComponent(name: "Greeting", text: "Good morning", sortIndex: 0))
    return ComponentsView()
        .modelContainer(container)
        .environment(HabitStatusModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-status.json")))
        .environment(WeatherModel())
        .environment(GitHubModel())
        .environment(DuolingoModel())
        .environment(CalendarModel())
}

#Preview("Empty") {
    ComponentsView()
        .modelContainer(for: [ListEntry.self, TextComponent.self], inMemory: true)
        .environment(HabitStatusModel(url: FileManager.default.temporaryDirectory.appendingPathComponent("preview-status.json")))
        .environment(WeatherModel())
        .environment(GitHubModel())
        .environment(DuolingoModel())
        .environment(CalendarModel())
}

extension SectionToggleHeader where Accessory == EmptyView {
    init(title: String, count: Int, isExpanded: Binding<Bool>) {
        self.init(title: title, count: count, isExpanded: isExpanded) { EmptyView() }
    }
}
