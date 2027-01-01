#!/usr/bin/env bash
# Verify the commands documented in doc/installation/install.md in a disposable
# compatibility container, against the locally built dist/ assets.
#
# Usage: test-install-docs.sh <image> <version>
#   image: a mdagile-compat-<target> image (see scripts/test-compat.sh)
set -euo pipefail

IMAGE="${1:?usage: test-install-docs.sh <image> <version>}"
VERSION="${2:?usage: test-install-docs.sh <image> <version>}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

for f in "$ROOT/dist/SHA256SUMS" "$ROOT/dist/install.sh"; do
  [ -f "$f" ] || { echo "error: $f missing (run 'make checksums' first)" >&2; exit 1; }
done

echo "=== test-install-docs: $IMAGE ==="

read -r -d '' CONTAINER_SCRIPT <<'INNER_SCRIPT' || true
set -euo pipefail

useradd -m tester
echo 'tester ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/tester

release=/tmp/release
mkdir -p "$release/download/v$MDAGILE_VERSION" "$release/latest/download"
cp /repo/dist/*.deb /repo/dist/*.rpm /repo/dist/*.vsix /repo/dist/install.sh /repo/dist/SHA256SUMS "$release/download/v$MDAGILE_VERSION/"
cp /repo/dist/*.deb /repo/dist/*.rpm /repo/dist/*.vsix /repo/dist/install.sh /repo/dist/SHA256SUMS "$release/latest/download/"
chmod -R a+rX "$release"

su tester -c "DOC=/repo/doc/installation/install.md RELEASE_DIR=$release VERSION=$MDAGILE_VERSION bash /repo/scripts/install-docs-scenarios.sh"
INNER_SCRIPT

docker run --rm \
  -v "$ROOT:/repo:ro" \
  -e "MDAGILE_VERSION=$VERSION" \
  "$IMAGE" \
  bash -c "$CONTAINER_SCRIPT"

echo "=== test-install-docs: $IMAGE: PASSED ==="
