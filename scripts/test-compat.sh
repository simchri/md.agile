#!/usr/bin/env bash
# Run the prebuilt test binaries and the package-install smoke test inside one
# compatibility container (docker/compat/<target>.Dockerfile).
#
# The test binaries are built once, in the release build image, by
# scripts/build-compat-tests.sh; this script only *runs* them natively on the
# target distro (the repo is mounted at the same absolute path, so the
# CARGO_BIN_EXE_* paths baked into the test binaries stay valid).
#
# Usage: test-compat.sh <target> <version>
#   target: basename of a docker/compat/*.Dockerfile (e.g. debian-12)
set -euo pipefail

TARGET="${1:?usage: test-compat.sh <target> <version>}"
VERSION="${2:?usage: test-compat.sh <target> <version>}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCKERFILE="$ROOT/docker/compat/$TARGET.Dockerfile"
TEST_LIST="$ROOT/target/compat-tests.txt"
IMAGE="mdagile-compat-$TARGET"

[ -f "$DOCKERFILE" ] || { echo "error: no such target '$TARGET' ($DOCKERFILE)" >&2; exit 1; }
[ -f "$TEST_LIST" ] || { echo "error: $TEST_LIST missing; run scripts/build-compat-tests.sh first" >&2; exit 1; }

case "$(sed -n 's/^FROM \(.*\)/\1/p' "$DOCKERFILE")" in
  debian:*|ubuntu:*) PACKAGING_SYSTEM=debian ;;
  *) PACKAGING_SYSTEM=rpm ;;
esac

echo "=== test-compat: $TARGET ==="
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$ROOT/docker/compat" >/dev/null

echo "--- running prebuilt test binaries on $TARGET ---"
# Runs as the host user (like the dev image) with a throwaway HOME so tests can
# create git repos and config without touching anything real.
docker run --rm \
  --user "$(id -u):$(id -g)" \
  -e HOME=/tmp/home \
  -v "$ROOT:$ROOT" \
  -w "$ROOT/crates/cli" \
  "$IMAGE" \
  bash -c 'set -euo pipefail; mkdir -p "$HOME"; while read -r exe; do echo "### $exe"; "$exe"; done < "'"$TEST_LIST"'"'

echo "--- package install smoke test on $TARGET ---"
"$ROOT/scripts/smoketest-install.sh" "$PACKAGING_SYSTEM" "$VERSION" "$IMAGE"

echo "--- release installer scenarios on $TARGET ---"
"$ROOT/scripts/test-release-installer.sh" "$IMAGE" "$VERSION"

echo "--- documented install commands on $TARGET ---"
"$ROOT/scripts/test-install-docs.sh" "$IMAGE" "$VERSION"

echo "=== test-compat: $TARGET: PASSED ==="
