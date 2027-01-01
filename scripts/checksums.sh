#!/usr/bin/env bash
# Write dist/SHA256SUMS covering every release asset in dist/ (.deb, .rpm,
# .vsix and the release installer, when present) and verify each asset against
# it. Fails if there are no assets.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../dist"

shopt -s nullglob
assets=(*.deb *.rpm *.vsix)
[ -f install.sh ] && assets+=(install.sh)
if [ "${#assets[@]}" -eq 0 ]; then
  echo "error: no release assets found in dist/ (run 'make package-all' first)" >&2
  exit 1
fi

sha256sum -- "${assets[@]}" > SHA256SUMS
sha256sum --check --strict SHA256SUMS
