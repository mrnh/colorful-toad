# Colorful Toad

An iOS habit tracking app built with SwiftUI and SwiftData.

## Requirements

- Xcode 16 or later (the project uses folder-synced groups, project format 77)
- iOS 17.0+ deployment target

## Getting started

1. Open `ColorfulToad.xcodeproj` in Xcode.
2. Select the **ColorfulToad** target → *Signing & Capabilities* and pick your team.
   Change the bundle identifier (`com.example.ColorfulToad`) to one you own.
3. Run on a simulator or device (⌘R). Run tests with ⌘U.

New files added to `ColorfulToad/` or `ColorfulToadTests/` on disk are picked up by
Xcode automatically, no need to drag them into the project.

## Structure

```
ColorfulToad/
├── ColorfulToadApp.swift      App entry point, sets up the SwiftData container
├── Models/
│   ├── Habit.swift            @Model: name, emoji, color, completions + streak logic
│   ├── HabitCompletion.swift  @Model: one check-off on a given day
│   └── HabitColor.swift       Color palette enum
├── Views/
│   ├── HabitListView.swift    Home screen: list of habits, add/delete
│   ├── HabitRowView.swift     Row with a "done today" toggle and streak
│   ├── HabitDetailView.swift  Stats, 14-day history (tap to toggle), edit form
│   └── AddHabitView.swift     Sheet to create a habit
├── Preview/
│   └── PreviewData.swift      In-memory sample data for SwiftUI previews
└── Assets.xcassets            App icon (empty slot) and accent color
ColorfulToadTests/
└── HabitTests.swift           Swift Testing tests for streak and toggle logic
```

## Design decisions

- **SwiftUI + SwiftData**, no third-party dependencies.
- **Views talk to models directly** (`@Query`, `@Bindable`). That is Apple's recommended
  pattern for SwiftData and keeps the boilerplate small. Introduce view models or a
  service layer once logic outgrows the model extensions.
- **Completions are their own model**, one row per day checked, so history,
  streaks and statistics can be computed without schema changes.
- Habits are **daily only** for now. Weekly targets, reminders, widgets and iCloud
  sync are natural next steps.
