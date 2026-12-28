#!/usr/bin/env bash
# Updates the pinned VS Code version used by the extension integration tests
# (VSCODE_VERSION in extensions/vscode/.vscode-test.mjs) to the latest stable release.
# Requires: curl, python3
set -euo pipefail

CONFIG="$(dirname "$0")/../../extensions/vscode/.vscode-test.mjs"

VERSION=$(curl -fsSL "https://update.code.visualstudio.com/api/releases/stable" \
    | python3 -c "import sys,json; print(json.load(sys.stdin)[0])")
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Error: could not determine the latest VS Code version (got '$VERSION')" >&2
    exit 1
fi

echo "VS Code = $VERSION"
sed -i -E "s|^(const VSCODE_VERSION = \")[^\"]+|\1${VERSION}|" "$CONFIG"
grep "^const VSCODE_VERSION" "$CONFIG"
