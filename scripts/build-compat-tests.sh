#!/usr/bin/env bash
# Build (but don't run) the cargo test binaries of the cli/lsp crate and write
# their absolute paths to target/compat-tests.txt, for scripts/test-compat.sh.
# Run inside the dev container. Doc tests are not included (they need cargo).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

mkdir -p target
output="$(cargo test --no-run -p mdagile 2>&1)"
echo "$output"

# Lines look like: "  Executable tests/acceptance.rs (target/debug/deps/acceptance-1a2b)"
echo "$output" | sed -n 's/^ *Executable .* (\(.*\))$/\1/p' | while read -r exe; do
  echo "$ROOT/$exe"
done > target/compat-tests.txt

[ -s target/compat-tests.txt ] || { echo "error: no test executables found" >&2; exit 1; }
