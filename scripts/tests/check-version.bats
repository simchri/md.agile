#!/usr/bin/env bats
# Tests for scripts/check-version.sh: the current workspace version must be a
# legal next version compared to the last release tag (vX.Y.Z).

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"
  CHECK="$REPO_ROOT/scripts/check-version.sh"

  # A throwaway repo standing in for the project: Cargo.toml + release tags.
  PROJECT="$BATS_TEST_TMPDIR/project"
  mkdir -p "$PROJECT"
  git -C "$PROJECT" init -q
  git -C "$PROJECT" config user.email "test@example.com"
  git -C "$PROJECT" config user.name "test"
  export MDAGILE_ROOT="$PROJECT"
}

# project_at <version> [tag...]: set the workspace version and create release tags.
project_at() {
  local version="$1"
  shift
  printf '[workspace]\nmembers = ["crates/cli"]\n\n[workspace.package]\nversion = "%s"\nedition = "2024"\n' \
    "$version" > "$PROJECT/Cargo.toml"
  git -C "$PROJECT" add Cargo.toml
  git -C "$PROJECT" commit -q -m "version $version"
  local tag
  for tag in "$@"; do
    git -C "$PROJECT" tag "$tag"
  done
}

@test "first release 1.0.0 is accepted" {
  project_at 1.0.0

  run "$CHECK"

  [ "$status" -eq 0 ]
}

@test "first release other than 1.0.0 is rejected" {
  project_at 0.1.0

  run "$CHECK"

  [ "$status" -ne 0 ]
  [[ "$output" == *"1.0.0"* ]]
}

@test "patch bump is accepted" {
  project_at 1.2.4 v1.2.3

  run "$CHECK"

  [ "$status" -eq 0 ]
}

@test "minor bump with reset patch is accepted" {
  project_at 1.3.0 v1.2.3

  run "$CHECK"

  [ "$status" -eq 0 ]
}

@test "major bump with reset minor and patch is accepted" {
  project_at 2.0.0 v1.2.3

  run "$CHECK"

  [ "$status" -eq 0 ]
}

@test "the same version as the last release is rejected" {
  project_at 1.2.3 v1.2.3

  run "$CHECK"

  [ "$status" -ne 0 ]
  [[ "$output" == *"nothing new"* ]]
}

@test "a lower version than the last release is rejected" {
  project_at 1.2.2 v1.2.3

  run "$CHECK"

  [ "$status" -ne 0 ]
}

@test "a skipped patch number is rejected" {
  project_at 1.2.5 v1.2.3

  run "$CHECK"

  [ "$status" -ne 0 ]
}

@test "a skipped minor number is rejected" {
  project_at 1.4.0 v1.2.3

  run "$CHECK"

  [ "$status" -ne 0 ]
}

@test "a skipped major number is rejected" {
  project_at 3.0.0 v1.2.3

  run "$CHECK"

  [ "$status" -ne 0 ]
}

@test "a minor bump that keeps the patch is rejected" {
  project_at 1.3.3 v1.2.3

  run "$CHECK"

  [ "$status" -ne 0 ]
}

@test "a major bump that keeps the minor is rejected" {
  project_at 2.1.0 v1.2.3

  run "$CHECK"

  [ "$status" -ne 0 ]
}

@test "a pre-release suffix is rejected" {
  project_at 1.0.0-rc1

  run "$CHECK"

  [ "$status" -ne 0 ]
  [[ "$output" == *"malformed"* ]]
}

@test "a malformed version is rejected" {
  project_at 1.0

  run "$CHECK"

  [ "$status" -ne 0 ]
  [[ "$output" == *"malformed"* ]]
}

@test "the highest release tag is the last release, not the newest created" {
  project_at 1.10.1 v1.10.0 v1.9.0

  run "$CHECK"

  [ "$status" -eq 0 ]
}

@test "tags that are not stable releases are ignored" {
  project_at 1.0.0 v0.9.0-rc1 nightly

  run "$CHECK"

  [ "$status" -eq 0 ]
}

@test "the tag being released is excluded with --exclude-tag" {
  project_at 1.2.4 v1.2.3 v1.2.4

  run "$CHECK" --exclude-tag v1.2.4

  [ "$status" -eq 0 ]
}

@test "the failure message names the last release, the current version and the allowed versions" {
  project_at 1.2.5 v1.2.3

  run "$CHECK"

  [ "$status" -ne 0 ]
  [[ "$output" == *"last release: 1.2.3"* ]]
  [[ "$output" == *"current version: 1.2.5"* ]]
  [[ "$output" == *"1.2.4"* ]]
  [[ "$output" == *"1.3.0"* ]]
  [[ "$output" == *"2.0.0"* ]]
}
