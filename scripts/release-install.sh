#!/usr/bin/env bash
# Interactive installer for mdagile GitHub Release packages (Linux x86_64).
# Published as the release asset `install.sh` (built from this file by
# `make package-release-installer`); not the from-source installer
# scripts/install.sh.
#
# Usage: install.sh [--version X.Y.Z]
#
# Installs the latest stable release by default. Always installs the CLI and
# the language server; asks (default: no) about the GUI, autogit and, if `code`
# is on PATH, the VS Code extension. Every downloaded asset is verified against
# the release's SHA256SUMS before anything is installed. Needs an interactive
# terminal and a non-root user; sudo is used only for the package manager.
#
# Test hooks: MDAGILE_RELEASE_BASE_URL (default: the GitHub releases URL; any
# curl-readable URL, incl. file://, laid out like GitHub releases) and
# MDAGILE_OS_RELEASE (default: /etc/os-release).
set -euo pipefail

BASE_URL="${MDAGILE_RELEASE_BASE_URL:-https://github.com/simchri/md.agile/releases}"
OS_RELEASE="${MDAGILE_OS_RELEASE:-/etc/os-release}"

die() {
  echo "error: $*" >&2
  exit 1
}

VERSION=""
while [ $# -gt 0 ]; do
  case "$1" in
    --version)
      [ $# -ge 2 ] || die "--version needs a value (e.g. --version 1.0.0)"
      VERSION="${2#v}"
      shift 2
      ;;
    -h|--help)
      echo "usage: install.sh [--version X.Y.Z]"
      exit 0
      ;;
    *) die "unknown argument '$1' (usage: install.sh [--version X.Y.Z])" ;;
  esac
done

if [ -n "$VERSION" ] && ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  die "invalid version '$VERSION' (expected X.Y.Z)"
fi

# --- preconditions: nothing below changes the system ---
[ "$(id -u)" -ne 0 ] || die "do not run this installer as root; it uses sudo for the package manager itself"
{ : </dev/tty; } 2>/dev/null || die "an interactive terminal is required (no /dev/tty available)"
[ "$(uname -m)" = "x86_64" ] || die "unsupported architecture '$(uname -m)' (only x86_64 is supported)"

[ -r "$OS_RELEASE" ] || die "cannot read $OS_RELEASE; unsupported system"
os_id="$(. "$OS_RELEASE" && echo "${ID:-}")"
os_version="$(. "$OS_RELEASE" && echo "${VERSION_ID:-}")"
case "$os_id:$os_version" in
  debian:12|debian:13|ubuntu:22.04|ubuntu:24.04) FAMILY=deb ;;
  rocky:10|rocky:10.*|fedora:43) FAMILY=rpm ;;
  *) die "unsupported system '$os_id $os_version' (supported: Debian 12/13, Ubuntu 22.04/24.04, Rocky Linux 10, Fedora 43)" ;;
esac

for tool in curl sha256sum sudo; do
  command -v "$tool" >/dev/null 2>&1 || die "required tool '$tool' not found"
done
if [ "$FAMILY" = deb ]; then
  command -v apt-get >/dev/null 2>&1 || die "apt-get not found"
else
  command -v dnf >/dev/null 2>&1 || die "dnf not found"
fi

WORKDIR="$(mktemp -d)"
chmod 755 "$WORKDIR" # readable by the package manager's unprivileged download user
trap 'rm -rf "$WORKDIR"' EXIT

fetch() { # fetch <url> <output file>
  curl -fsSL --retry 2 -o "$2" "$1" || die "download failed: $1"
}

# --- resolve the version ---
if [ -z "$VERSION" ]; then
  fetch "$BASE_URL/latest/download/SHA256SUMS" "$WORKDIR/latest.sums"
  if [ "$FAMILY" = deb ]; then
    VERSION="$(sed -n 's/^[0-9a-f]\{64\} [ *]mdagile-cli_\(.*\)_amd64\.deb$/\1/p' "$WORKDIR/latest.sums" | head -n1)"
  else
    VERSION="$(sed -n 's/^[0-9a-f]\{64\} [ *]mdagile-cli-\(.*\)-1\.x86_64\.rpm$/\1/p' "$WORKDIR/latest.sums" | head -n1)"
  fi
  [ -n "$VERSION" ] || die "could not determine the latest version from $BASE_URL/latest/download/SHA256SUMS"
fi
echo "Installing mdagile $VERSION"
RELEASE_URL="$BASE_URL/download/v$VERSION"

pkg_file() { # pkg_file <name>
  if [ "$FAMILY" = deb ]; then
    echo "$1_${VERSION}_amd64.deb"
  else
    echo "$1-${VERSION}-1.x86_64.rpm"
  fi
}

fetch "$RELEASE_URL/SHA256SUMS" "$WORKDIR/SHA256SUMS"

# --- ask which optional components to install ---
ask() { # ask <question>; default No
  local answer
  read -r -p "$1 [y/N] " answer </dev/tty || answer=""
  [[ "$answer" =~ ^[Yy]([Ee][Ss])?$ ]]
}

PACKAGES=(mdagile-cli mdagile-lsp)
ask "Install the GUI (mdagile-gui)?" && PACKAGES+=(mdagile-gui)
ask "Install autogit (mdagile-autogit)?" && PACKAGES+=(mdagile-autogit)

VSIX=""
if command -v code >/dev/null 2>&1; then
  if ask "Install the VS Code extension for the current user?"; then
    VSIX="mdagile-vscode-$VERSION.vsix"
  fi
fi

# --- download and verify everything before installing anything ---
ASSETS=()
for pkg in "${PACKAGES[@]}"; do
  ASSETS+=("$(pkg_file "$pkg")")
done
[ -z "$VSIX" ] || ASSETS+=("$VSIX")

for asset in "${ASSETS[@]}"; do
  grep -F -q " $asset" "$WORKDIR/SHA256SUMS" || die "$asset is not listed in SHA256SUMS; is $VERSION a valid release?"
  fetch "$RELEASE_URL/$asset" "$WORKDIR/$asset"
  (cd "$WORKDIR" && grep -F " $asset" SHA256SUMS | sha256sum --check --strict --quiet -) \
    || die "checksum verification failed for $asset; nothing was installed"
done
echo "All downloads verified against SHA256SUMS."

# --- install ---
FILES=()
for pkg in "${PACKAGES[@]}"; do
  FILES+=("$WORKDIR/$(pkg_file "$pkg")")
done

if [ "$FAMILY" = deb ]; then
  # Absolute paths: a bare relative name would be read as apt's package/release syntax.
  sudo apt-get install -y --allow-downgrades "${FILES[@]}"
  uninstall_cmd="sudo apt-get remove -y ${PACKAGES[*]}"
else
  sudo dnf install -y "${FILES[@]}"
  uninstall_cmd="sudo dnf remove -y ${PACKAGES[*]}"
fi

if [ -n "$VSIX" ]; then
  code --install-extension "$WORKDIR/$VSIX" --force
  echo "Note: the VS Code extension needs the language server (agilels), which is installed with mdagile-lsp."
fi

echo ""
echo "mdagile $VERSION installed. To uninstall:"
echo "  $uninstall_cmd"
[ -z "$VSIX" ] || echo "  code --uninstall-extension mdagile.mdagile"
echo "To update, run this installer again (or install newer packages with your package manager)."
