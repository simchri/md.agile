#!/usr/bin/env bats
# Tests for scripts/check-version-consistency.sh: every crate must take its
# version from the workspace (version.workspace = true), so Cargo.toml stays
# the single source of truth.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"
  CHECK="$REPO_ROOT/scripts/check-version-consistency.sh"

  PROJECT="$BATS_TEST_TMPDIR/project"
  mkdir -p "$PROJECT/crates/a" "$PROJECT/crates/b"
  printf '[workspace]\nmembers = ["crates/a", "crates/b"]\n\n[workspace.package]\nversion = "1.0.0"\n' \
    > "$PROJECT/Cargo.toml"
  export MDAGILE_ROOT="$PROJECT"
}

# crate <name> <version line>
crate() {
  printf '[package]\nname = "%s"\n%s\nedition = "2024"\n\n[dependencies]\nserde = { version = "1" }\n' \
    "$1" "$2" > "$PROJECT/crates/$1/Cargo.toml"
}

@test "crates that take the workspace version are accepted" {
  crate a 'version.workspace = true'
  crate b 'version.workspace = true'

  run "$CHECK"

  [ "$status" -eq 0 ]
}

@test "a crate with its own version is rejected and named" {
  crate a 'version.workspace = true'
  crate b 'version = "0.3.0"'

  run "$CHECK"

  [ "$status" -ne 0 ]
  [[ "$output" == *"crates/b/Cargo.toml"* ]]
}

@test "a crate without any version declaration is rejected" {
  crate a 'version.workspace = true'
  crate b ''

  run "$CHECK"

  [ "$status" -ne 0 ]
  [[ "$output" == *"crates/b/Cargo.toml"* ]]
}

@test "dependency version requirements are not mistaken for the crate version" {
  crate a 'version.workspace = true'
  crate b 'version.workspace = true'

  run "$CHECK"

  [ "$status" -eq 0 ]
}
