#!/usr/bin/env bash
# CHANGELOG.md handling for releases (Keep a Changelog style).
#
#   release-notes.sh check [X.Y.Z]           Unreleased has at least one entry, or (with a
#                                            version) that version's section already has
#                                            entries (a re-run after a failed release)
#   release-notes.sh extract <X.Y.Z>         print the body of a version's section
#   release-notes.sh prepare <X.Y.Z> [date]  turn Unreleased into "## [X.Y.Z] - date"
#                                            and add a fresh, empty Unreleased
#
# An "entry" is a list item ("- ...") inside the section. MDAGILE_ROOT
# (default: the repository containing this script) selects the project.
set -euo pipefail

ROOT="${MDAGILE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
FILE="$ROOT/CHANGELOG.md"

die() { echo "error: $*" >&2; exit 1; }

[ -f "$FILE" ] || die "CHANGELOG.md not found in $ROOT"

# Body of the section whose heading starts with "## [<name>]", without
# leading/trailing blank lines. Prints nothing if the section is absent.
section_body() {
  awk -v name="$1" '
    /^## \[/ { in_section = (index($0, "## [" name "]") == 1); next }
    in_section { lines[++n] = $0 }
    END {
      first = 1; while (first <= n && lines[first] == "") first++
      last = n; while (last >= first && lines[last] == "") last--
      for (i = first; i <= last; i++) print lines[i]
    }
  ' "$FILE"
}

has_section() { grep -qF "## [$1]" "$FILE"; }

require_entries() {
  section_body "$1" | grep -qE '^[[:space:]]*-[[:space:]]' \
    || die "section [$1] in CHANGELOG.md has no entries"
}

cmd="${1:-}"
case "$cmd" in
  check)
    version="${2:-}"
    if [ -n "$version" ] && has_section "$version"; then
      require_entries "$version"
      echo "CHANGELOG.md: [$version] already has entries (release notes prepared earlier)"
    else
      has_section Unreleased || die "CHANGELOG.md has no [Unreleased] section"
      require_entries Unreleased
      echo "CHANGELOG.md: [Unreleased] has entries"
    fi
    ;;
  extract)
    version="${2:?usage: release-notes.sh extract <X.Y.Z>}"
    has_section "$version" || die "CHANGELOG.md has no section for $version"
    require_entries "$version"
    section_body "$version"
    ;;
  prepare)
    version="${2:?usage: release-notes.sh prepare <X.Y.Z> [date]}"
    date="${3:-$(date +%F)}"
    has_section Unreleased || die "CHANGELOG.md has no [Unreleased] section"
    has_section "$version" && die "CHANGELOG.md already has a section for $version"
    require_entries Unreleased
    tmp="$(mktemp)"
    awk -v version="$version" -v date="$date" '
      index($0, "## [Unreleased]") == 1 {
        print; print ""; print "## [" version "] - " date; next
      }
      { print }
    ' "$FILE" > "$tmp"
    mv "$tmp" "$FILE"
    ;;
  *)
    die "usage: release-notes.sh check | extract <X.Y.Z> | prepare <X.Y.Z> [date]"
    ;;
esac
