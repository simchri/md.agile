#!/usr/bin/env bash
# Check that the workspace version in Cargo.toml is a legal next version
# compared to the last release tag (vX.Y.Z).
#
# Accepted, relative to the last release X.Y.Z:
#   X.Y.(Z+1)   fix / internal change
#   X.(Y+1).0   addition
#   (X+1).0.0   breaking change
# With no previous release tag the version must be exactly 1.0.0. The same
# version as the last release is rejected (nothing new to release), as is
# anything lower, skipped, or carrying a pre-release/build suffix.
#
# Usage: check-version.sh [--exclude-tag vX.Y.Z]
#   --exclude-tag: ignore this tag when looking for the last release (used
#                  when checking a release whose own tag already exists).
#
# MDAGILE_ROOT (default: the repository containing this script) selects the
# project to check; it lets the tests use a throwaway repository.
set -euo pipefail

EXCLUDE_TAG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --exclude-tag)
      EXCLUDE_TAG="${2:?--exclude-tag needs a tag (e.g. v1.2.3)}"
      shift 2
      ;;
    *)
      echo "usage: check-version.sh [--exclude-tag vX.Y.Z]" >&2
      exit 2
      ;;
  esac
done

ROOT="${MDAGILE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
cd "$ROOT"

STABLE='^[0-9]+\.[0-9]+\.[0-9]+$'

current="$(awk '
  /^\[/ { in_section = ($0 == "[workspace.package]") }
  in_section && /^version[[:space:]]*=/ { gsub(/^[^"]*"|".*$/, ""); print; exit }
' Cargo.toml)"

if ! [[ "$current" =~ $STABLE ]]; then
  echo "error: malformed workspace version '$current' in Cargo.toml (expected X.Y.Z, no suffix)" >&2
  exit 1
fi

last="$(git tag --list 'v*' --sort=-v:refname \
  | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
  | grep -vxF -- "$EXCLUDE_TAG" \
  | head -n1 | sed 's/^v//' || true)"

if [ -z "$last" ]; then
  if [ "$current" = "1.0.0" ]; then
    echo "version $current: first release, OK"
    exit 0
  fi
  echo "error: no previous release tag; the first release must be version 1.0.0" >&2
  echo "  current version: $current" >&2
  exit 1
fi

IFS=. read -r last_major last_minor last_patch <<< "$last"
allowed=(
  "$last_major.$last_minor.$((last_patch + 1))"
  "$last_major.$((last_minor + 1)).0"
  "$((last_major + 1)).0.0"
)

for version in "${allowed[@]}"; do
  if [ "$current" = "$version" ]; then
    echo "version $current: OK (last release: $last)"
    exit 0
  fi
done

if [ "$current" = "$last" ]; then
  echo "error: version $current is the same as the last release; nothing new to release (bump the version)" >&2
else
  echo "error: version $current is not a legal next version" >&2
fi
echo "  last release: $last" >&2
echo "  current version: $current" >&2
echo "  allowed next versions: ${allowed[*]}" >&2
exit 1
