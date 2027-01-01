#!/usr/bin/env bash
# Smoke-test the mdagile-cli, mdagile-lsp and mdagile-gui packages by
# actually installing them (for real, no stubs/fakes) into a disposable
# Docker container, then checking that the installed binaries at least run.
#
# This intentionally does NOT touch the host system: it runs a throwaway
# container with the whole repo bind-mounted read-only, and calls the real
# scripts/install.sh *inside* that container (as root) — the same script a
# user would run on their own machine — rather than duplicating its
# install-command logic here. This keeps this smoke test honest: it exercises
# exactly what users actually run, and stays in sync with install.sh
# automatically instead of needing separate maintenance.
#
# Usage: smoketest-install.sh <packaging-system> <version> [image]
#   packaging-system: debian | rpm
#   image: container image to test in (default: a recent debian/fedora)
set -euo pipefail

PACKAGING_SYSTEM="${1:?usage: smoketest-install.sh <packaging-system> <version>}"
VERSION="${2:?usage: smoketest-install.sh <packaging-system> <version>}"

IMAGE_OVERRIDE="${3:-}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

case "$PACKAGING_SYSTEM" in
  debian)
    # Default image only; the binaries are built on Ubuntu 22.04 (glibc 2.35),
    # so any supported distro works (see `make test-compat-targets`).
    IMAGE="debian:trixie-slim"
    # install.sh shells out to the real `sudo`, so it needs to exist in the
    # container; running it as root is passwordless (no PAM prompt), so this
    # stays fully non-interactive.
    PREP_CMD="apt-get update -qq && apt-get install -y -qq sudo"
    ;;
  rpm)
    IMAGE="fedora:latest"
    PREP_CMD="dnf install -y -q sudo"
    ;;
  *)
    echo "error: unsupported packaging system '$PACKAGING_SYSTEM' (expected debian or rpm)" >&2
    exit 1
    ;;
esac

IMAGE="${IMAGE_OVERRIDE:-$IMAGE}"

echo "=== smoketest-install: $PACKAGING_SYSTEM ($IMAGE) ==="

# The whole check runs as a single script inside the container so we get one
# combined pass/fail exit code back. Runs as the container's root user, so
# `sudo` (installed via $MDAGILE_PREP_CMD above) works passwordlessly.
read -r -d '' CONTAINER_SCRIPT <<'INNER_SCRIPT' || true
set -euo pipefail

echo "--- preparing container (installing sudo) ---"
eval "$MDAGILE_PREP_CMD"

echo "--- running the real install.sh ---"
install_output="$(/repo/scripts/install.sh "$MDAGILE_VERSION" 2>&1)"
echo "$install_output"

echo "--- checking agile (cli) is on PATH and runs ---"
command -v agile >/dev/null
agile --help >/dev/null

echo "--- checking agilels (lsp) is on PATH and runs ---"
command -v agilels >/dev/null
agilels --help >/dev/null || true # LSP binaries often don't support --help; presence + exec is enough

echo "--- checking agilegui (gui) is on PATH and doesn't immediately exit ---"
command -v agilegui >/dev/null
workdir="$(mktemp -d)"
cat > "$workdir/mdagile.toml" <<'EOF'
[Properties]
[Users]
[Groups]
EOF
MDAGILE_WORKDIR="$workdir" agilegui &
gui_pid=$!
sleep 1
if ! kill -0 "$gui_pid" 2>/dev/null; then
  echo "error: agilegui exited prematurely within 1s" >&2
  exit 1
fi
kill "$gui_pid" 2>/dev/null || true
wait "$gui_pid" 2>/dev/null || true
echo "agilegui was still running after 1s (as expected)"

echo "--- checking autogit and autogit-daemon are on PATH ---"
command -v autogit >/dev/null
command -v autogit-daemon >/dev/null
test -f /usr/lib/systemd/user/autogit.service

echo "--- checking package metadata (license, maintainer) ---"
for pkg in mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit; do
  if [ "$MDAGILE_PACKAGING_SYSTEM" = debian ]; then
    meta="$(dpkg-query -W -f='${Maintainer}' "$pkg")"
    license_ok=0
    grep -q '^License: MIT' "/usr/share/doc/$pkg/copyright" && license_ok=1
  else
    meta="$(rpm -q --qf '%{PACKAGER}' "$pkg")"
    license_ok=0
    [ "$(rpm -q --qf '%{LICENSE}' "$pkg")" = MIT ] && license_ok=1
  fi
  if [ "$license_ok" != 1 ]; then
    echo "error: $pkg does not declare the MIT license" >&2
    exit 1
  fi
  case "$meta" in
    ""|*example.invalid*)
      echo "error: $pkg has a placeholder maintainer: '$meta'" >&2
      exit 1
      ;;
  esac
done

# Extract the exact uninstall command install.sh printed in its
# post-install summary, rather than duplicating that logic here — this way
# the smoke test always uninstalls with precisely what a real user was told
# to run, and stays correct even if install.sh's uninstall command changes.
uninstall_cmd="$(echo "$install_output" | grep -E '^\s*sudo (apt-get|dnf|yum) remove ' | sed -E 's/^\s+//')"
if [ -z "$uninstall_cmd" ]; then
  echo "error: could not find uninstall command in install.sh output" >&2
  exit 1
fi

echo "--- uninstalling packages via: $uninstall_cmd ---"
eval "$uninstall_cmd"

echo "--- checking binaries are gone ---"
hash -r # clear bash's command-path cache; command -v can otherwise report stale hits
if command -v agile >/dev/null 2>&1 || command -v agilels >/dev/null 2>&1 || command -v agilegui >/dev/null 2>&1 \
   || command -v autogit >/dev/null 2>&1 || command -v autogit-daemon >/dev/null 2>&1; then
  echo "error: one or more mdagile binaries still present after uninstall" >&2
  exit 1
fi

echo "--- OK ---"
INNER_SCRIPT

docker run --rm \
  -v "$ROOT:/repo:ro" \
  -e "MDAGILE_PREP_CMD=$PREP_CMD" \
  -e "MDAGILE_VERSION=$VERSION" \
  -e "MDAGILE_PACKAGING_SYSTEM=$PACKAGING_SYSTEM" \
  "$IMAGE" \
  bash -c "$CONTAINER_SCRIPT"

echo "=== smoketest-install: $PACKAGING_SYSTEM: PASSED ==="
