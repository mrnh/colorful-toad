# Colorful Toad: working rules

iOS app (SwiftUI). Xcode project: `ColorfulToad.xcodeproj`, app code in `ColorfulToad/`,
tests in `ColorfulToadTests/`, home screen widget in `ColorfulToadWidget/`
(target `ColorfulToadWidgetExtension`, Info.plist in `Config/`). Folder-synced groups: new files on disk are picked up automatically.
Bundle ID: `com.mrnh.ColorfulToad` (tests: `com.mrnh.ColorfulToadTests`, widget: `com.mrnh.ColorfulToad.Widget`).

## Scope
- Do not build features that were not discussed with Marian first. Ask before adding anything.

## Git
- Commit and push **directly to `main`**. No pull requests.
- If a branch is ever used, delete it (locally and on GitHub) once it is merged into `main`.

## Versioning
- Semantic versioning MAJOR.MINOR.PATCH, stored as `MARKETING_VERSION` in the project;
  the build number (`CURRENT_PROJECT_VERSION`) goes up by 1 with every bump.
- Every change pushed to `main` gets a bump, in the same commit:
  - `major`: big or breaking changes
  - `minor`: new features
  - `patch`: fixes and small changes
- Run `scripts/bump-version.sh <major|minor|patch> "what changed"`. It updates the project
  and `CHANGELOG.md`. Commit, then tag `vX.Y.Z` and push the tag.

## Testing
- Run the unit tests (`xcodebuild test`) for **every** change.
- **No simulator check** by Claude, for any bump. Marian does the first hands-on testing of new
  features.
- After every **minor or major** bump, remind Marian to test the new feature in the simulator or on the
  device, and keep reminding in later replies until they confirm it was tested.
