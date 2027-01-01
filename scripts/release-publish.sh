#!/usr/bin/env bash
# Final step of a release, run by the release workflow after all checks passed:
#   1. turn CHANGELOG.md [Unreleased] into the dated version section and commit
#   2. create the tag v<version> on that commit (the last action before
#      publishing, so a failed run never leaves a tag behind)
#   3. push the commit and the tag
#   4. create the GitHub release with the notes and every asset in dist/
#
# MDAGILE_DRY_RUN=1 runs every check (tag free, branch up to date, assets and
# release notes present) and stops before the commit, tag, push and release.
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

# The checks take long; refuse to publish if the branch moved meanwhile.
git fetch --quiet origin "$BRANCH"
[ "$(git rev-parse HEAD)" = "$(git rev-parse "origin/$BRANCH")" ] \
  || die "HEAD differs from origin/$BRANCH: the branch moved since the checks started; re-run the release"

shopt -s nullglob
assets=(dist/*.deb dist/*.rpm dist/*.vsix dist/SHA256SUMS dist/install.sh)
existing=()
for asset in "${assets[@]}"; do [ -f "$asset" ] && existing+=("$asset"); done
[ "${#existing[@]}" -gt 0 ] || die "no release assets found in dist/"

"$(dirname "${BASH_SOURCE[0]}")/release-notes.sh" check "$version"
if [ -n "${MDAGILE_DRY_RUN:-}" ]; then
  echo "dry run: would publish $tag with ${#existing[@]} assets; nothing was committed, tagged or pushed"
  exit 0
fi

notes_file="$(mktemp)"
trap 'rm -f "$notes_file"' EXIT

scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
notes="$scripts_dir/release-notes.sh"

# A previous run may have failed after committing the notes (the tag was rolled
# back, see below); then the version section exists already and is reused.
# Otherwise this fails, before anything is changed, when there are no notes.
"$notes" check "$version"
if ! grep -qF "## [$version]" CHANGELOG.md; then
  "$notes" prepare "$version"
  git add CHANGELOG.md
  git commit -q -m "Release $tag" -m "Release notes for $version."
fi
"$notes" extract "$version" > "$notes_file"

git tag -a "$tag" -m "Release $tag"
# --atomic: the tag is never pushed unless the branch update is accepted too.
git push --atomic origin "HEAD:refs/heads/$BRANCH" "refs/tags/$tag"

if ! "$GH" release create "$tag" --title "$tag" --notes-file "$notes_file" --verify-tag "${existing[@]}"; then
  # Roll back so the release can simply be re-run: without a tag the version
  # check accepts the same version again. The notes commit stays (it is reused).
  echo "error: creating the release failed; removing tag $tag and any partial release" >&2
  "$GH" release delete "$tag" --yes --cleanup-tag || true
  git push origin ":refs/tags/$tag" || true
  git tag -d "$tag" >/dev/null
  exit 1
fi
echo "published $tag"
