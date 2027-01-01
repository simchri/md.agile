#!/usr/bin/env bash
# Run the release installer scenarios (scripts/release-installer-scenarios.sh)
# in a disposable compatibility container, against the locally built dist/
# assets laid out like a GitHub release (served through file:// URLs).
#
# Usage: test-release-installer.sh <image> <version>
#   image: a mdagile-compat-<target> image (see scripts/test-compat.sh)
set -euo pipefail

IMAGE="${1:?usage: test-release-installer.sh <image> <version>}"
VERSION="${2:?usage: test-release-installer.sh <image> <version>}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

for f in "$ROOT/dist/SHA256SUMS" "$ROOT/dist/install.sh"; do
  [ -f "$f" ] || { echo "error: $f missing (run 'make checksums' first)" >&2; exit 1; }
done

echo "=== test-release-installer: $IMAGE ==="

read -r -d '' CONTAINER_SCRIPT <<'INNER_SCRIPT' || true
set -euo pipefail

useradd -m tester
echo 'tester ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/tester

# Lay out the assets like GitHub releases: download/v<version>/* plus
# latest/download/*.
release=/tmp/release
mkdir -p "$release/download/v$MDAGILE_VERSION" "$release/latest/download"
cp /repo/dist/*.deb /repo/dist/*.rpm /repo/dist/*.vsix /repo/dist/SHA256SUMS "$release/download/v$MDAGILE_VERSION/"
cp /repo/dist/*.deb /repo/dist/*.rpm /repo/dist/*.vsix /repo/dist/SHA256SUMS "$release/latest/download/"
cp /repo/dist/install.sh /tmp/install.sh
chmod -R a+rX /tmp/release /tmp/install.sh

su tester -c "INSTALLER=/tmp/install.sh RELEASE_DIR=$release VERSION=$MDAGILE_VERSION bash /repo/scripts/release-installer-scenarios.sh"
INNER_SCRIPT

docker run --rm \
  -v "$ROOT:/repo:ro" \
  -e "MDAGILE_VERSION=$VERSION" \
  "$IMAGE" \
  bash -c "$CONTAINER_SCRIPT"

echo "=== test-release-installer: $IMAGE: PASSED ==="
