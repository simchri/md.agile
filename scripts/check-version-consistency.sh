#!/usr/bin/env bash
# Check that every workspace member takes its version from the workspace
# (`version.workspace = true` in [package]), so the version in Cargo.toml is
# the single source of truth for the CLI, the language server, the GUI and the
# release artifacts derived from it (package names, .vsix; see the Makefile's
# VERSION). The VS Code extension's package.json keeps a placeholder version on
# purpose: the .vsix is built with `--no-update-package-json`.
#
# MDAGILE_ROOT (default: the repository containing this script) selects the
# project to check; it lets the tests use a throwaway project.
set -euo pipefail

ROOT="${MDAGILE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
cd "$ROOT"

failed=0
for manifest in crates/*/Cargo.toml; do
  declaration="$(awk '
    /^\[/ { in_package = ($0 == "[package]") }
    in_package && /^version/ { print; exit }
  ' "$manifest")"
  if ! [[ "$declaration" =~ ^version\.workspace[[:space:]]*=[[:space:]]*true$ ]]; then
    echo "error: $manifest must declare 'version.workspace = true' in [package] (found: '${declaration:-no version}')" >&2
    failed=1
  fi
done

[ "$failed" -eq 0 ] || exit 1
echo "all crates take the workspace version"
