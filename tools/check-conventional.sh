#!/usr/bin/env bash
# Checks that the given PR title and/or commit subjects follow Conventional Commits
# (https://www.conventionalcommits.org/), e.g. "feat: ...", "fix(nginx): ...", "feat!: ...".
#
# Usage:
#   tools/check-conventional.sh --title "feat: add foo"
#   tools/check-conventional.sh --commits origin/master..HEAD
set -euo pipefail

TYPES="feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert"
PATTERN="^(${TYPES})(\([a-z0-9._/-]+\))?!?: [^ ].*"

failed=0
check() {
    local kind="$1" subject="$2"
    if [[ "$subject" =~ $PATTERN ]]; then
        echo "ok:   $kind: $subject"
    else
        echo "FAIL: $kind: $subject"
        failed=1
    fi
}

while [ $# -gt 0 ]; do
    case "$1" in
        --title)
            check "PR title" "$2"; shift 2 ;;
        --commits)
            while IFS= read -r subject; do
                [ -n "$subject" ] && check "commit" "$subject"
            done < <(git log --no-merges --format='%s' "$2")
            shift 2 ;;
        *)
            echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

if [ "$failed" -ne 0 ]; then
    cat <<MSG

Titles must follow Conventional Commits: <type>[(scope)][!]: <description>
Allowed types: ${TYPES//|/, }
Use "feat" for new features (minor bump), "!" or a "BREAKING CHANGE:" footer for
breaking changes (major bump); everything else results in a patch release.
See https://www.conventionalcommits.org/
MSG
    exit 1
fi
