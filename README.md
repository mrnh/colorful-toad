# Colorful Toad

An iOS habit tracking app, built with SwiftUI. Bottom navigation: Widgets (opens at launch),
Components, Settings (app version).

- **Components:** a list with a section per kind. Habits have a name, icon, shape, color, size and
  status reset (interval and reset time), plus icon/shape size and color and an optional styled text
  (top, center or bottom). Size is picked on a small 8 × 4 grid. Texts have a name (only shown in the app), the text shown in widgets, a size, font,
  text size, bold/italic, alignment and color; text that doesn't fit is cut off with "…".
  Delete (with confirmation), reorder and duplicate via Edit.
- **Habit status:** tap a habit in a widget to mark it done (tap again to undo). Done habits fade to
  50 % with a green checkmark, everywhere. The status resets to open at the habit's reset time
  (default 00:00) on each due day. In Edit mode on Components, a status pill (Open/Done) toggles it too.
- **Widgets:** design medium home screen widgets by dragging components onto an 8 × 4 grid (each
  takes its width × height in cells), move placed tiles by dragging, or drop them on the bin to
  remove them. Pick a design on the home screen via Edit Widget. Changes to a component show up in
  every widget that uses it.

## Requirements

- Xcode 16 or later
- iOS 17.0+

## Getting started

1. Open `ColorfulToad.xcodeproj` in Xcode.
2. In the **ColorfulToad** target's *Signing & Capabilities*, pick your team (bundle ID: `com.mrnh.ColorfulToad`).
3. Run with ⌘R, test with ⌘U.

## Versioning

Semantic versioning (MAJOR.MINOR.PATCH) with a build number. See [CHANGELOG.md](CHANGELOG.md)
and `scripts/bump-version.sh`.
