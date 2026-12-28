#!/usr/bin/env bash
# Updates the npm dependencies of the VS Code extension: `npm update` for
# range-versioned ones (respecting package.json) and the latest release for
# exactly pinned ones, then rewrites package-lock.json.
# Not touched on purpose: @types/vscode (must match engines.vscode in
# package.json) and @types/node (must match the Node major of the image).
# Requires: docker (UID and USER exported, as by the Makefile)
set -euo pipefail

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$REPO"

docker compose run --rm -T vscode-container -c '
set -euo pipefail
npm update
for pkg in $(node -e "
  const p = require(\"./package.json\");
  const all = { ...p.dependencies, ...p.devDependencies };
  for (const [name, range] of Object.entries(all)) {
    if (/^\d/.test(range) && name !== \"@types/vscode\") console.log(name);
  }
"); do
  npm install --save-exact "$pkg@latest"
done
'
