#!/usr/bin/env bats
# Tests for scripts/release-retract.sh: undo a release whose workflow failed so
# that the version can be released again.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"
  RETRACT="$REPO_ROOT/scripts/release-retract.sh"

  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
  export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com

  ORIGIN="$BATS_TEST_TMPDIR/origin.git"
  git init -q --bare "$ORIGIN"
  PROJECT="$BATS_TEST_TMPDIR/project"
  git init -q -b main "$PROJECT"
  printf '[workspace.package]\nversion = "1.0.0"\n' > "$PROJECT/Cargo.toml"
  git -C "$PROJECT" add -A
  git -C "$PROJECT" commit -q -m release
  git -C "$PROJECT" tag -a v1.0.0 -m v1.0.0
  git -C "$PROJECT" remote add origin "$ORIGIN"
  git -C "$PROJECT" push -q origin main v1.0.0

  GH_LOG="$BATS_TEST_TMPDIR/gh.log"
  GH_STUB="$BATS_TEST_TMPDIR/gh-stub.sh"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\n' "$GH_LOG" > "$GH_STUB"
  chmod +x "$GH_STUB"

  export MDAGILE_ROOT="$PROJECT"
  export GH="$GH_STUB"
}

@test "removes the tag locally and on origin" {
  run "$RETRACT" 1.0.0

  [ "$status" -eq 0 ]
  [ -z "$(git -C "$PROJECT" tag --list)" ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
}

@test "deletes the github release" {
  run "$RETRACT" 1.0.0

  [ "$status" -eq 0 ]
  grep -q '^release delete v1.0.0 --yes$' "$GH_LOG"
}

@test "requires a version argument" {
  run "$RETRACT"

  [ "$status" -ne 0 ]
  [ -n "$(git -C "$ORIGIN" tag --list)" ]
}
