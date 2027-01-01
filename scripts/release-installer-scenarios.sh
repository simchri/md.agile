#!/usr/bin/env bash
# Scenarios for scripts/release-install.sh. Runs inside a compatibility
# container, as a non-root user with passwordless sudo, with the release assets
# laid out like GitHub releases under $RELEASE_DIR (see
# scripts/test-release-installer.sh). The installer's prompts are driven through
# a pty (`script`), since it insists on an interactive terminal.
set -uo pipefail

INSTALLER="${INSTALLER:?}"
RELEASE_DIR="${RELEASE_DIR:?}"
VERSION="${VERSION:?}"
export MDAGILE_RELEASE_BASE_URL="file://$RELEASE_DIR"

STUB_BIN="$HOME/stub-bin"
CODE_LOG="$HOME/code-calls.log"
OUT=""
STATUS=0

installed() { [ -x "/usr/bin/$1" ]; }

reset_system() {
  local pkgs=() p
  for p in mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit; do
    if command -v dpkg-query >/dev/null 2>&1; then
      dpkg-query -W "$p" >/dev/null 2>&1 && pkgs+=("$p")
    else
      rpm -q "$p" >/dev/null 2>&1 && pkgs+=("$p")
    fi
  done
  if [ "${#pkgs[@]}" -gt 0 ]; then
    if command -v apt-get >/dev/null 2>&1; then
      sudo apt-get remove -y "${pkgs[@]}" >/dev/null 2>&1
    else
      sudo dnf remove -y "${pkgs[@]}" >/dev/null 2>&1
    fi
  fi
  rm -rf "$STUB_BIN" "$CODE_LOG"
}

add_code_stub() {
  mkdir -p "$STUB_BIN"
  printf '#!/bin/sh\necho "$@" >> "%s"\n' "$CODE_LOG" > "$STUB_BIN/code"
  chmod +x "$STUB_BIN/code"
}

# run_installer <answers, one per line> [installer args...]; sets OUT and STATUS
run_installer() {
  local answers="$1"
  shift
  OUT="$(printf '%s' "$answers" | PATH="$STUB_BIN:$PATH" script -qec "bash $INSTALLER $*" /dev/null 2>&1)"
  STATUS=$?
}

fail() {
  echo "FAIL: $*" >&2
  echo "$OUT" | sed 's/^/    | /' >&2
  return 1
}

nothing_installed() {
  local b
  for b in agile agilels agilegui autogit; do
    ! installed "$b" || fail "$b was installed but should not have been" || return 1
  done
}

it_installs_cli_and_lsp_only_when_all_optional_prompts_are_declined() {
  run_installer $'n\nn\n'
  [ "$STATUS" -eq 0 ] || { fail "installer exited $STATUS"; return 1; }
  installed agile && installed agilels || { fail "cli/lsp missing"; return 1; }
  ! installed agilegui && ! installed autogit || { fail "declined component was installed"; return 1; }
}

it_installs_the_gui_when_accepted() {
  run_installer $'y\nn\n'
  [ "$STATUS" -eq 0 ] && installed agile && installed agilegui && ! installed autogit || fail "unexpected result"
}

it_installs_autogit_when_accepted() {
  run_installer $'n\ny\n'
  [ "$STATUS" -eq 0 ] && installed agile && installed autogit && ! installed agilegui || fail "unexpected result"
}

it_installs_an_exact_version() {
  run_installer $'n\nn\n' --version "$VERSION"
  [ "$STATUS" -eq 0 ] && installed agile || fail "unexpected result"
}

it_rejects_an_unknown_version_without_changes() {
  run_installer $'n\nn\n' --version 9.9.9
  [ "$STATUS" -ne 0 ] || { fail "expected failure"; return 1; }
  nothing_installed
}

it_rejects_an_invalid_checksum_without_changes() {
  local bad="$HOME/bad-release"
  rm -rf "$bad" && cp -r "$RELEASE_DIR" "$bad"
  local f
  for f in "$bad/download/v$VERSION/"mdagile-cli[_-]*; do echo tamper >> "$f"; done
  OUT="$(printf 'n\nn\n' | MDAGILE_RELEASE_BASE_URL="file://$bad" script -qec "bash $INSTALLER --version $VERSION" /dev/null 2>&1)"
  STATUS=$?
  [ "$STATUS" -ne 0 ] || { fail "expected failure"; return 1; }
  echo "$OUT" | grep -q "checksum verification failed" || { fail "no checksum error reported"; return 1; }
  nothing_installed
}

it_rejects_an_unsupported_system_without_changes() {
  local fake="$HOME/os-release"
  printf 'ID=arch\nVERSION_ID=rolling\n' > "$fake"
  OUT="$(printf 'n\nn\n' | MDAGILE_OS_RELEASE="$fake" script -qec "bash $INSTALLER" /dev/null 2>&1)"
  STATUS=$?
  [ "$STATUS" -ne 0 ] || { fail "expected failure"; return 1; }
  echo "$OUT" | grep -q "unsupported system" || { fail "no unsupported-system error"; return 1; }
  nothing_installed
}

it_refuses_to_run_without_a_terminal() {
  OUT="$(bash "$INSTALLER" </dev/null 2>&1 </dev/null)"
  STATUS=$?
  [ "$STATUS" -ne 0 ] || { fail "expected failure"; return 1; }
  echo "$OUT" | grep -q "interactive terminal" || { fail "no terminal error"; return 1; }
  nothing_installed
}

it_refuses_to_run_as_root() {
  OUT="$(printf 'n\nn\n' | sudo script -qec "bash $INSTALLER" /dev/null 2>&1)"
  STATUS=$?
  [ "$STATUS" -ne 0 ] || { fail "expected failure"; return 1; }
  echo "$OUT" | grep -q "do not run this installer as root" || { fail "no root error"; return 1; }
  nothing_installed
}

it_does_not_ask_about_vscode_without_the_code_command() {
  run_installer $'n\nn\n'
  [ "$STATUS" -eq 0 ] && ! echo "$OUT" | grep -q "VS Code" || fail "asked about VS Code or failed"
}

it_installs_the_vscode_extension_when_accepted() {
  add_code_stub
  run_installer $'n\nn\ny\n'
  [ "$STATUS" -eq 0 ] && grep -q -- "--install-extension .*mdagile-vscode-$VERSION.vsix" "$CODE_LOG" || fail "code was not asked to install the vsix"
}

it_skips_the_vscode_extension_when_declined() {
  add_code_stub
  run_installer $'n\nn\nn\n'
  [ "$STATUS" -eq 0 ] && [ ! -e "$CODE_LOG" ] || fail "extension install was attempted"
}

failed=0
for t in $(declare -F | awk '{print $3}' | grep '^it_'); do
  reset_system
  if "$t"; then
    echo "ok   $t"
  else
    echo "FAIL $t"
    failed=$((failed + 1))
  fi
done
reset_system
[ "$failed" -eq 0 ] || { echo "$failed scenario(s) failed" >&2; exit 1; }
echo "all release-installer scenarios passed"
