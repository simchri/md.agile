#!/usr/bin/env bash
# Local release step, run by `make release` after all checks passed:
#   1. turn CHANGELOG.md [Unreleased] into the dated version section and commit
#      (skipped if an earlier attempt already did that)
#   2. create the tag v<version> on that commit
#   3. push the commit and the tag atomically
# Pushing the tag starts the release workflow, which checks everything again
# and publishes the GitHub release (see release-publish.sh).
#
# If the push fails, the notes commit and the tag are undone, so nothing is
# left over and the release can simply be re-run.
#
# MDAGILE_ROOT (default: the repository containing this script) selects the
# project; MDAGILE_RELEASE_BRANCH (default: main) is the branch pushed to.
set -euo pipefail

ROOT="${MDAGILE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
BRANCH="${MDAGILE_RELEASE_BRANCH:-main}"
notes="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/release-notes.sh"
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

# The checks take long; refuse to release if the branch moved meanwhile.
git fetch --quiet origin "$BRANCH"
[ "$(git rev-parse HEAD)" = "$(git rev-parse "origin/$BRANCH")" ] \
  || die "HEAD differs from origin/$BRANCH: the branch moved since the checks started; re-run the release"

# Fails, before anything is changed, when there are no release notes.
"$notes" check "$version"

start_head="$(git rev-parse HEAD)"
if ! grep -qF "## [$version]" CHANGELOG.md; then
  "$notes" prepare "$version"
  git add CHANGELOG.md
  git commit -q -m "Release $tag" -m "Release notes for $version."
fi

git tag -a "$tag" -m "Release $tag"
# --atomic: the tag is never pushed unless the branch update is accepted too.
if ! git push --atomic origin "HEAD:refs/heads/$BRANCH" "refs/tags/$tag"; then
  echo "error: push failed; undoing the notes commit and the tag" >&2
  git tag -d "$tag" >/dev/null
  git reset -q --hard "$start_head"
  exit 1
fi
echo "pushed $tag; the release workflow publishes it (gh run watch)"
