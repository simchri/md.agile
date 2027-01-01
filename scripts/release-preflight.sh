#!/usr/bin/env bash
# Git-state checks that must hold before a release is triggered:
#   - no uncommitted or untracked changes
#   - on the release branch (default: main; MDAGILE_RELEASE_BRANCH overrides)
#   - HEAD is exactly origin/<branch> (everything is pushed, nothing behind)
#   - the tag v<version> does not exist yet, locally or on origin
#
# MDAGILE_ROOT (default: the repository containing this script) selects the
# project to check.
set -euo pipefail

ROOT="${MDAGILE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
BRANCH="${MDAGILE_RELEASE_BRANCH:-main}"
cd "$ROOT"

die() { echo "error: $*" >&2; exit 1; }

version="$(awk '
  /^\[/ { in_section = ($0 == "[workspace.package]") }
  in_section && /^version[[:space:]]*=/ { gsub(/^[^"]*"|".*$/, ""); print; exit }
' Cargo.toml)"
[ -n "$version" ] || die "no workspace version found in Cargo.toml"
tag="v$version"

[ -z "$(git status --porcelain)" ] || die "uncommitted or untracked changes in the working tree"

current="$(git rev-parse --abbrev-ref HEAD)"
[ "$current" = "$BRANCH" ] || die "releases are made from '$BRANCH', but the current branch is '$current'"

git fetch --quiet --tags origin
[ "$(git rev-parse HEAD)" = "$(git rev-parse "origin/$BRANCH")" ] \
  || die "HEAD differs from origin/$BRANCH (push or pull first)"

if git rev-parse --quiet --verify "refs/tags/$tag" >/dev/null; then
  die "tag $tag already exists"
fi

echo "release pre-flight OK: $tag from $BRANCH"
