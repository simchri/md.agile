#!/usr/bin/env bash
# Run on the host, like install.sh, so the package manager removes deployed
# files and runs package removal hooks (including autogit's user service).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGING_SYSTEM="$("$ROOT/scripts/detect-packaging-system.sh" value)"
PACKAGES=(mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit)

case "$PACKAGING_SYSTEM" in
  debian)
    cmd=(sudo apt-get remove -y "${PACKAGES[@]}")
    ;;
  rpm)
    if command -v dnf >/dev/null 2>&1; then
      cmd=(sudo dnf remove -y "${PACKAGES[@]}")
    elif command -v yum >/dev/null 2>&1; then
      cmd=(sudo yum remove -y "${PACKAGES[@]}")
    else
      echo "error: neither dnf nor yum found on this host" >&2
      exit 1
    fi
    ;;
  *)
    echo "error: unsupported packaging system '$PACKAGING_SYSTEM'" >&2
    exit 1
    ;;
esac

echo "Removing installed mdagile packages system-wide (requires sudo):"
echo "  ${cmd[*]}"
"${cmd[@]}"

if command -v code >/dev/null 2>&1; then
  extensions="$(code --list-extensions)"
  if grep -Fxiq 'mdagile.mdagile' <<< "$extensions"; then
    echo "Removing the VS Code extension: mdagile.mdagile"
    code --uninstall-extension mdagile.mdagile
  else
    echo "Note: the mdagile VS Code extension is not installed for this user."
  fi
else
  echo "Note: 'code' was not found on PATH; skipping VS Code extension removal."
  echo "To remove it later: code --uninstall-extension mdagile.mdagile"
fi

echo "Uninstall finished. User data, project files and Docker resources were preserved."
