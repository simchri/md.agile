#!/usr/bin/env bash
# CI step of a release, run by the release workflow on the tag v<version> after
# all checks passed: create the GitHub release (not a draft) with the release
# notes for the version and every asset in dist/. Performs no git writes.
#
# If creating the release fails, the partial release is deleted. The tag stays;
# `make release-retract VERSION=<version>` removes it so the version can be
# released again.
#
# GH (default: gh) is the GitHub CLI; MDAGILE_ROOT (default: the repository
# containing this script) selects the project.
set -euo pipefail

ROOT="${MDAGILE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
GH="${GH:-gh}"
notes="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/release-notes.sh"
cd "$ROOT"

die() { echo "error: $*" >&2; exit 1; }

version="$(awk '
  /^\[/ { in_section = ($0 == "[workspace.package]") }
  in_section && /^version[[:space:]]*=/ { gsub(/^[^"]*"|".*$/, ""); print; exit }
' Cargo.toml)"
[ -n "$version" ] || die "no workspace version found in Cargo.toml"
tag="v$version"

git tag --points-at HEAD | grep -qxF "$tag" \
  || die "the checkout is not tagged $tag (the Cargo.toml version); publish runs on the release tag"

shopt -s nullglob
assets=(dist/*.deb dist/*.rpm dist/*.vsix dist/SHA256SUMS dist/install.sh)
existing=()
for asset in "${assets[@]}"; do [ -f "$asset" ] && existing+=("$asset"); done
[ "${#existing[@]}" -gt 0 ] || die "no release assets found in dist/"

notes_file="$(mktemp)"
trap 'rm -f "$notes_file"' EXIT
"$notes" extract "$version" > "$notes_file"

if ! "$GH" release create "$tag" --title "$tag" --notes-file "$notes_file" --verify-tag "${existing[@]}"; then
  echo "error: creating the release failed; deleting any partial release (the tag stays)" >&2
  "$GH" release delete "$tag" --yes || true
  exit 1
fi
echo "published $tag"
