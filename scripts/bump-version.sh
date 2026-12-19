#!/usr/bin/env bash
# Bump the app version (semantic versioning) and the build number.
#
#   scripts/bump-version.sh major "Short description"   # 1.4.2 -> 2.0.0  breaking / big changes
#   scripts/bump-version.sh minor "Short description"   # 1.4.2 -> 1.5.0  new features
#   scripts/bump-version.sh patch "Short description"   # 1.4.2 -> 1.4.3  fixes and small changes
#
# Updates MARKETING_VERSION and CURRENT_PROJECT_VERSION (build number, +1 on every bump)
# in the Xcode project and adds an entry to CHANGELOG.md. It does not commit; commit
# the change together with the work it describes, then tag it: git tag vX.Y.Z
set -euo pipefail

cd "$(dirname "$0")/.."
PBXPROJ="ColorfulToad.xcodeproj/project.pbxproj"
CHANGELOG="CHANGELOG.md"

part="${1:-}"
description="${2:-}"
if [[ ! "$part" =~ ^(major|minor|patch)$ || -z "$description" ]]; then
  echo "usage: $0 major|minor|patch \"description\"" >&2
  exit 1
fi

current=$(grep -m1 -Eo 'MARKETING_VERSION = [0-9]+\.[0-9]+\.[0-9]+' "$PBXPROJ" | awk '{print $3}')
build=$(grep -m1 -Eo 'CURRENT_PROJECT_VERSION = [0-9]+' "$PBXPROJ" | awk '{print $3}')
IFS=. read -r major minor patch <<<"$current"

case "$part" in
  major) major=$((major + 1)); minor=0; patch=0 ;;
  minor) minor=$((minor + 1)); patch=0 ;;
  patch) patch=$((patch + 1)) ;;
esac
new="$major.$minor.$patch"
new_build=$((build + 1))

# perl -pi works the same on macOS and Linux (unlike sed -i).
perl -pi -e "s/MARKETING_VERSION = [0-9]+\.[0-9]+\.[0-9]+;/MARKETING_VERSION = $new;/g" "$PBXPROJ"
perl -pi -e "s/CURRENT_PROJECT_VERSION = [0-9]+;/CURRENT_PROJECT_VERSION = $new_build;/g" "$PBXPROJ"

entry=$(printf "## [%s] - %s (build %s)\n\n- %s\n" "$new" "$(date +%Y-%m-%d)" "$new_build" "$description")
NEW_ENTRY="$entry" perl -0pi -e 's/(<!-- next-version -->\n)/$1\n$ENV{NEW_ENTRY}\n/' "$CHANGELOG"

echo "$current ($build) -> $new ($new_build)"
