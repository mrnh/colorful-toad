# Colorful Toad: working rules

iOS app (SwiftUI). Xcode project: `ColorfulToad.xcodeproj`, app code in `ColorfulToad/`,
tests in `ColorfulToadTests/`. Folder-synced groups: new files on disk are picked up automatically.

## Git
- Commit and push **directly to `main`**. No feature branches, no pull requests.

## Versioning
- Semantic versioning MAJOR.MINOR.PATCH, stored as `MARKETING_VERSION` in the project;
  the build number (`CURRENT_PROJECT_VERSION`) goes up by 1 with every bump.
- Every change pushed to `main` gets a bump, in the same commit:
  - `major`: big or breaking changes
  - `minor`: new features
  - `patch`: fixes and small changes
- Run `scripts/bump-version.sh <major|minor|patch> "what changed"`. It updates the project
  and `CHANGELOG.md`. Commit, then tag `vX.Y.Z` and push the tag.
