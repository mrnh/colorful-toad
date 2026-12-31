import SwiftData
import SwiftUI

/// Sheet to add a new text component (`component == nil`) or edit one: name, size, text and
/// styling. For a date component the text field is hidden: iOS supplies today's date.
/// Nothing is saved until the user taps Save.
struct TextEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(WeatherModel.self) private var weatherModel

    let component: TextComponent?
    let kind: TextKind
    let nextSortIndex: Int

    @State private var name: String
    @State private var size: EntryContainerSize
    @State private var style: TextStyle
    @State private var weather: WeatherOptions
    @State private var dateFormat: DateTextFormat
    @State private var calendarOptions: CalendarOptions
    @State private var newsOptions: NewsOptions
    @State private var showsBorder: Bool
    @State private var horizontalPadding: Double
    @State private var verticalAlignment: TextVerticalAlignment
    @State private var verticalPadding: Double
    @FocusState private var isNameFocused: Bool

    init(component: TextComponent?, kind: TextKind = .text, nextSortIndex: Int) {
        self.component = component
        self.kind = component?.kind ?? kind
        self.nextSortIndex = nextSortIndex
        _name = State(initialValue: component?.name ?? (kind == .text ? "" : kind.displayName))
        _size = State(initialValue: component?.size ?? Self.defaultSize(for: kind))
        _newsOptions = State(initialValue: component?.news ?? NewsOptions())
        _weather = State(initialValue: component?.weather ?? WeatherOptions())
        _dateFormat = State(initialValue: component?.dateFormat ?? .weekdayDayMonth)
        _calendarOptions = State(initialValue: component?.calendar ?? CalendarOptions())
        _style = State(initialValue: component?.style ?? TextStyle(text: ""))
        _showsBorder = State(initialValue: component?.showsBorder ?? false)
        _horizontalPadding = State(initialValue: component?.horizontalPadding ?? 0)
        _verticalPadding = State(initialValue: component?.verticalPadding ?? 0)
        _verticalAlignment = State(initialValue: component?.verticalAlignment ?? .center)
    }

    private var snapshot: TextSnapshot {
        TextSnapshot(
            id: component?.componentID ?? UUID(), name: name,
            text: style.text.isEmpty ? "Text" : style.text,
            width: size.width, height: size.height, font: style.font, textSize: style.textSize,
            colorHex: style.colorHex, isBold: style.isBold, isItalic: style.isItalic, alignment: style.alignment,
            kind: kind, weather: kind == .weather ? weather : nil,
            dateFormat: kind == .date ? dateFormat : nil,
            calendar: kind == .calendar ? calendarOptions : nil,
            lineSpacing: style.lineSpacing, showsBorder: showsBorder, isLight: style.isLight,
            horizontalPadding: horizontalPadding, verticalPadding: verticalPadding,
            news: kind == .news ? newsOptions : nil, verticalAlignment: verticalAlignment
        )
    }

    /// A new component's size in grid cells.
    static func defaultSize(for kind: TextKind) -> EntryContainerSize {
        switch kind {
        case .weather: EntryContainerSize(width: 6, height: 2)
        case .calendar: EntryContainerSize(width: 12, height: 4)
        case .news: EntryContainerSize(width: 20, height: 3)
        case .text, .date: EntryContainerSize(width: 4, height: 2)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .focused($isNameFocused)
                        .submitLabel(.done)
                } header: {
                    Text("Name")
                } footer: {
                    Text("Only shown in the app's lists.")
                }

                Section {
                    SizeSteppers(size: $size)
                    Toggle("Border", isOn: $showsBorder)
                    Picker("Vertical alignment", selection: $verticalAlignment) {
                        ForEach(TextVerticalAlignment.allCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                    Stepper(value: $horizontalPadding, in: TextSnapshot.paddingRange, step: 1) {
                        LabeledContent("Padding left/right", value: "\(Int(horizontalPadding)) pt")
                    }
                    Stepper(value: $verticalPadding, in: TextSnapshot.paddingRange, step: 1) {
                        LabeledContent("Padding top/bottom", value: "\(Int(verticalPadding)) pt")
                    }
                } header: {
                    Text("Size")
                } footer: {
                    Text("In cells of the widget grid: width 1–\(EntryContainerSize.widthRange.upperBound), height 1–\(EntryContainerSize.heightRange.upperBound).")
                }

                if kind == .weather {
                    WeatherOptionsSections(options: $weather)
                }

                if kind == .calendar {
                    CalendarOptionsSections(options: $calendarOptions)
                }

                if kind == .news {
                    Section {
                        Stepper(value: $newsOptions.count, in: NewsOptions.countRange) {
                            LabeledContent("Headlines", value: "\(newsOptions.count)")
                        }
                        Picker("List marker", selection: $newsOptions.bullet) {
                            ForEach(NewsBullet.allCases) { bullet in
                                Text(bullet.displayName).tag(bullet)
                            }
                        }
                        Picker("Long headlines", selection: $newsOptions.wrapsLines) {
                            Text("Cut off …").tag(false)
                            Text("Wrap").tag(true)
                        }
                    } header: {
                        Text("News")
                    } footer: {
                        Text("The top stories of tagesschau.de, worldwide, in the order its editors chose. Checked every 15 minutes (iOS may delay widget updates). On the home screen, tapping a headline opens the article.")
                    }
                }

                if kind == .date {
                    Section {
                        Picker("Format", selection: $dateFormat) {
                            ForEach(DateTextFormat.allCases) { format in
                                Text(format.text(for: .now)).tag(format)
                            }
                        }
                    } header: {
                        Text("Date")
                    } footer: {
                        Text("Names of days and months follow your iPhone's language.")
                    }
                }

                TextStyleSections(
                    style: $style,
                    textFooter: "Shown in the widget. Text that doesn't fit is cut off with “…”.",
                    showsTextField: kind == .text
                )
            }
            .scrollDismissesKeyboard(.interactively)
            // The preview stays pinned under the title bar; the form scrolls underneath.
            .safeAreaInset(edge: .top, spacing: 0) {
                ComponentPreview(size: size) {
                    TextTileView(text: snapshot, showsOutline: true)
                }
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(.bar)
            }
            .navigationTitle(component == nil ? "New \(kind.displayName)" : "Edit \(kind.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(EntryOrdering.normalizedTitle(name) == nil)
                }
            }
            .interactiveDismissDisabled(isNameFocused)
            // The preview shows real weather for the chosen place.
            .task(id: weather.location) {
                guard kind == .weather else { return }
                await weatherModel.refresh([weather.location], remembers: false)
            }
            .onAppear {
                if component == nil && kind == .text { isNameFocused = true }
            }
        }
    }

    private func save() {
        guard let newName = EntryOrdering.normalizedTitle(name) else { return }
        let target = component ?? TextComponent(name: newName, text: style.text, sortIndex: nextSortIndex)
        target.name = newName
        target.size = size
        target.style = style
        target.showsBorder = showsBorder
        target.horizontalPadding = horizontalPadding
        target.verticalPadding = verticalPadding
        target.verticalAlignment = verticalAlignment
        target.kind = kind
        if kind == .weather { target.weather = weather }
        if kind == .date { target.dateFormat = dateFormat }
        if kind == .calendar { target.calendar = calendarOptions }
        if kind == .news { target.news = newsOptions }
        if component == nil { modelContext.insert(target) }
        // Write now: autosave can lose the change if the app is closed right after.
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    TextEditorView(component: nil, nextSortIndex: 0)
        .modelContainer(for: TextComponent.self, inMemory: true)
        .environment(WeatherModel())
        .environment(CalendarModel())
}
