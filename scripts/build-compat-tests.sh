#!/usr/bin/env bash
# Build (but don't run) the cargo test binaries of the cli/lsp crate and write
# their absolute paths to $CARGO_TARGET_DIR/compat-tests.txt, for scripts/test-compat.sh.
# Run inside the release build container (CARGO_TARGET_DIR=target-release). Doc tests are not included (they need cargo).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

TARGET_DIR="${CARGO_TARGET_DIR:-target}"
mkdir -p "$TARGET_DIR"
output="$(cargo test --no-run -p mdagile 2>&1)"
echo "$output"

# Lines look like: "  Executable tests/acceptance.rs (target/debug/deps/acceptance-1a2b)"
echo "$output" | sed -n 's/^ *Executable .* (\(.*\))$/\1/p' | while read -r exe; do
  case "$exe" in /*) echo "$exe" ;; *) echo "$ROOT/$exe" ;; esac
done > "$TARGET_DIR/compat-tests.txt"

[ -s "$TARGET_DIR/compat-tests.txt" ] || { echo "error: no test executables found" >&2; exit 1; }
