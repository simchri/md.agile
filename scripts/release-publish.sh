#!/usr/bin/env bash
# Final step of a release, run by the release workflow after all checks passed:
#   1. turn CHANGELOG.md [Unreleased] into the dated version section and commit
#   2. create the tag v<version> on that commit (the last action before
#      publishing, so a failed run never leaves a tag behind)
#   3. push the commit and the tag
#   4. create the GitHub release with the notes and every asset in dist/
#
# GH (default: gh) is the GitHub CLI; MDAGILE_ROOT (default: the repository
# containing this script) selects the project; MDAGILE_RELEASE_BRANCH
# (default: main) is the branch pushed to.
set -euo pipefail

ROOT="${MDAGILE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
BRANCH="${MDAGILE_RELEASE_BRANCH:-main}"
GH="${GH:-gh}"
cd "$ROOT"

die() { echo "error: $*" >&2; exit 1; }

version="$(awk '
  /^\[/ { in_section = ($0 == "[workspace.package]") }
  in_section && /^version[[:space:]]*=/ { gsub(/^[^"]*"|".*$/, ""); print; exit }
' Cargo.toml)"
[ -n "$version" ] || die "no workspace version found in Cargo.toml"
tag="v$version"

if git rev-parse --quiet --verify "refs/tags/$tag" >/dev/null; then
  die "tag $tag already exists"
fi

shopt -s nullglob
assets=(dist/*.deb dist/*.rpm dist/*.vsix dist/SHA256SUMS dist/install.sh)
existing=()
for asset in "${assets[@]}"; do [ -f "$asset" ] && existing+=("$asset"); done
[ "${#existing[@]}" -gt 0 ] || die "no release assets found in dist/"

notes_file="$(mktemp)"
trap 'rm -f "$notes_file"' EXIT

# Fails (before anything is changed) when there are no release notes.
scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
"$scripts_dir/release-notes.sh" check
"$scripts_dir/release-notes.sh" prepare "$version"
"$scripts_dir/release-notes.sh" extract "$version" > "$notes_file"

git add CHANGELOG.md
git commit -q -m "Release $tag" -m "Release notes for $version."
git tag -a "$tag" -m "Release $tag"
git push origin "HEAD:refs/heads/$BRANCH" "refs/tags/$tag"

"$GH" release create "$tag" --title "$tag" --notes-file "$notes_file" --verify-tag "${existing[@]}"
echo "published $tag"
