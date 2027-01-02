#!/usr/bin/env bash
# Run the commands documented in doc/installation/install.md (the fenced blocks
# tagged `bash installer`) against the locally
# built release assets. Runs inside a compatibility container as a non-root
# user with passwordless sudo; see scripts/test-install-docs.sh.
#
# The documented GitHub URL is rewritten to a file:// release laid out like
# GitHub releases, and the documented example version to the locally built one.
set -uo pipefail

DOC="${DOC:?}"
RELEASE_DIR="${RELEASE_DIR:?}"
VERSION="${VERSION:?}"
export MDAGILE_RELEASE_BASE_URL="file://$RELEASE_DIR"

OUT=""
STATUS=0

if command -v apt-get >/dev/null 2>&1; then FAMILY=deb; else FAMILY=rpm; fi

installed() { [ -x "/usr/bin/$1" ]; }

reset_system() {
  local pkgs=() p
  for p in mdagile-cli mdagile-lsp mdagile-gui mdagile-autogit; do
    if [ "$FAMILY" = deb ]; then
      dpkg-query -W "$p" >/dev/null 2>&1 && pkgs+=("$p")
    else
      rpm -q "$p" >/dev/null 2>&1 && pkgs+=("$p")
    fi
  done
  if [ "${#pkgs[@]}" -gt 0 ]; then
    if [ "$FAMILY" = deb ]; then sudo apt-get remove -y "${pkgs[@]}" >/dev/null 2>&1; else sudo dnf remove -y "${pkgs[@]}" >/dev/null 2>&1; fi
  fi
  rm -rf "$HOME/work"
  mkdir -p "$HOME/work"
}

# doc_block <tag>: the rewritten commands of the fenced block tagged "bash <tag>"
doc_block() {
  awk -v tag="$1" '
    $0 == "```bash " tag { inblock = 1; next }
    inblock && $0 == "```" { exit }
    inblock { print }
  ' "$DOC" | sed \
    -e "s#https://github.com/simchri/md.agile/releases#$MDAGILE_RELEASE_BASE_URL#g" \
    -e "s#VERSION=[0-9.]*#VERSION=$VERSION#" \
    -e "s#--version [0-9.]*#--version $VERSION#"
}

# run_block <tag> [answers]: run the documented block in a scratch directory;
# blocks that are interactive get the answers through a pty.
run_block() {
  local tag="$1" answers="${2:-}" script="$HOME/block-$1.sh"
  doc_block "$tag" > "$script"
  [ -s "$script" ] || { OUT="no documented block tagged '$tag'"; STATUS=1; return; }
  if [ -n "$answers" ]; then
    OUT="$(cd "$HOME/work" && printf '%s' "$answers" | script -qec "bash -e $script" /dev/null 2>&1)"
  else
    OUT="$(cd "$HOME/work" && bash -e "$script" 2>&1)"
  fi
  STATUS=$?
}

fail() {
  echo "FAIL: $*" >&2
  echo "$OUT" | sed 's/^/    | /' >&2
  return 1
}

it_installs_the_latest_version_with_the_documented_installer_commands() {
  run_block installer $'n\nn\n'
  [ "$STATUS" -eq 0 ] && installed agile && installed agilels || fail "installer did not work"
}

it_leaves_no_installer_file_in_the_working_directory() {
  TMPDIR="$HOME/work" run_block installer $'n\nn\n'
  [ "$STATUS" -eq 0 ] || { fail "installer did not work"; return 1; }
  [ -z "$(find "$HOME/work" -mindepth 1 -print -quit)" ] || fail "installer left files in the working directory"
}

failed=0
for t in $(declare -F | awk '{print $3}' | grep '^it_'); do
  reset_system
  if "$t"; then echo "ok   $t"; else echo "FAIL $t"; failed=$((failed + 1)); fi
done
reset_system
[ "$failed" -eq 0 ] || { echo "$failed scenario(s) failed" >&2; exit 1; }
echo "all install-doc scenarios passed"
