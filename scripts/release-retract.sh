#!/usr/bin/env bash
# Undo a release whose workflow failed after the tag was pushed, so that the
# version can be released again: delete the GitHub release (if any) and the tag
# v<version>, on origin and locally. The release-notes commit stays on main;
# the next `make release` reuses it.
#
# Usage: release-retract.sh <X.Y.Z>
# GH (default: gh) is the GitHub CLI; MDAGILE_ROOT (default: the repository
# containing this script) selects the project.
set -euo pipefail

ROOT="${MDAGILE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
GH="${GH:-gh}"
cd "$ROOT"

version="${1:?usage: release-retract.sh <X.Y.Z>}"
tag="v$version"

"$GH" release delete "$tag" --yes || echo "note: no GitHub release $tag deleted"
git push origin ":refs/tags/$tag" || echo "note: tag $tag not deleted on origin"
git tag -d "$tag" >/dev/null 2>&1 || echo "note: no local tag $tag"
echo "retracted $tag"
