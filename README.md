# Colorful Toad

An iOS habit tracking app, built with SwiftUI. The main screen is a list: tap an entry to set
its name, icon, shape, color and time period; delete (with confirmation) and reorder via Edit. Bottom navigation: Habits, Widgets, Settings (empty for now).
In Widgets you design
medium home screen widgets (text, font, size, up to five toggles), then pick one on the home screen via
Edit Widget. Toggles can be tapped right on the home screen.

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
