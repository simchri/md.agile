#!/usr/bin/env bats
# Tests for scripts/release-preflight.sh: the git-state checks that must hold
# before a release is triggered (clean tree, release branch, pushed, tag free).

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"
  PREFLIGHT="$REPO_ROOT/scripts/release-preflight.sh"

  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
  export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com

  git init -q --bare "$BATS_TEST_TMPDIR/origin.git"
  PROJECT="$BATS_TEST_TMPDIR/project"
  git init -q -b main "$PROJECT"
  printf '[workspace.package]\nversion = "1.0.0"\n' > "$PROJECT/Cargo.toml"
  git -C "$PROJECT" add -A
  git -C "$PROJECT" commit -q -m initial
  git -C "$PROJECT" remote add origin "$BATS_TEST_TMPDIR/origin.git"
  git -C "$PROJECT" push -q origin main
  export MDAGILE_ROOT="$PROJECT"
}

@test "a clean, pushed checkout of main without the tag passes" {
  run "$PREFLIGHT"

  [ "$status" -eq 0 ]
}

@test "uncommitted changes are rejected" {
  echo change >> "$PROJECT/Cargo.toml"

  run "$PREFLIGHT"

  [ "$status" -ne 0 ]
  [[ "$output" == *"uncommitted"* ]]
}

@test "untracked files are rejected" {
  echo x > "$PROJECT/stray.txt"

  run "$PREFLIGHT"

  [ "$status" -ne 0 ]
  [[ "$output" == *"uncommitted"* ]]
}

@test "a branch other than main is rejected" {
  git -C "$PROJECT" switch -q -c feature

  run "$PREFLIGHT"

  [ "$status" -ne 0 ]
  [[ "$output" == *"main"* ]]
}

@test "commits that are not pushed are rejected" {
  git -C "$PROJECT" commit -q --allow-empty -m local-only

  run "$PREFLIGHT"

  [ "$status" -ne 0 ]
  [[ "$output" == *"origin/main"* ]]
}

@test "a tag that already exists for the version is rejected" {
  git -C "$PROJECT" tag v1.0.0

  run "$PREFLIGHT"

  [ "$status" -ne 0 ]
  [[ "$output" == *"v1.0.0"* ]]
}
