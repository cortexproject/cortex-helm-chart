#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-}"

current_version=$(grep '^version:' Chart.yaml | awk '{print $2}')
echo "Current version: $current_version"

if [ -n "$VERSION" ]; then
    new_version="$VERSION"
else
    # Derive the bump from commit subjects (squash-merged PR titles) since the last release tag,
    # using conventional-commit prefixes: "type!:" or "BREAKING CHANGE" -> major, "feat:" -> minor, else patch.
    last_tag="v$current_version"
    if git rev-parse -q --verify "refs/tags/$last_tag" >/dev/null; then
        subjects=$(git log --format='%s%n%b' "$last_tag"..HEAD)
    else
        echo "Tag $last_tag not found; defaulting to patch bump."
        subjects=""
    fi
    echo "Changes since $last_tag:"
    echo "$subjects"

    if echo "$subjects" | grep -qE '^[a-zA-Z]+(\([^)]*\))?!:|BREAKING CHANGE'; then
        echo "Found breaking change, applying major bump."
        bump="major"
    elif echo "$subjects" | grep -qE '^feat(\([^)]*\))?:'; then
        echo "Found feat, applying minor bump."
        bump="minor"
    else
        echo "Defaulting to patch bump."
        bump="patch"
    fi

    IFS='.' read -r -a parts <<< "$current_version"
    major="${parts[0]}"
    minor="${parts[1]}"
    patch="${parts[2]}"

    case "$bump" in
        major) major=$((major + 1)); minor=0; patch=0 ;;
        minor) minor=$((minor + 1)); patch=0 ;;
        patch) patch=$((patch + 1)) ;;
    esac
    new_version="$major.$minor.$patch"
fi

echo "New version: $new_version"

# Update Chart.yaml
# Using temp file for portability
sed "s/^version: .*/version: $new_version/" Chart.yaml > Chart.yaml.tmp && mv Chart.yaml.tmp Chart.yaml

echo "Successfully bumped version to $new_version"
