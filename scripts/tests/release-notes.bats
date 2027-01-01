#!/usr/bin/env bats
# Tests for scripts/release-notes.sh (CHANGELOG.md handling, Keep a Changelog
# style): check, extract and prepare subcommands.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"
  NOTES="$REPO_ROOT/scripts/release-notes.sh"

  PROJECT="$BATS_TEST_TMPDIR/project"
  mkdir -p "$PROJECT"
  export MDAGILE_ROOT="$PROJECT"
}

write_changelog() {
  cat > "$PROJECT/CHANGELOG.md"
}

@test "check accepts an Unreleased section with an entry" {
  write_changelog <<'E'
# Changelog

## [Unreleased]

### Added
- a new thing

## [1.0.0] - 2027-01-01

### Added
- first release
E

  run "$NOTES" check

  [ "$status" -eq 0 ]
}

@test "check rejects an Unreleased section without entries" {
  write_changelog <<'E'
# Changelog

## [Unreleased]

### Added

## [1.0.0] - 2027-01-01

### Added
- first release
E

  run "$NOTES" check

  [ "$status" -ne 0 ]
  [[ "$output" == *"Unreleased"* ]]
}

@test "check rejects a missing CHANGELOG.md" {
  run "$NOTES" check

  [ "$status" -ne 0 ]
  [[ "$output" == *"CHANGELOG.md"* ]]
}

@test "check rejects a changelog without an Unreleased section" {
  write_changelog <<'E'
# Changelog

## [1.0.0] - 2027-01-01

### Added
- first release
E

  run "$NOTES" check

  [ "$status" -ne 0 ]
  [[ "$output" == *"Unreleased"* ]]
}

@test "extract prints the body of the requested version only" {
  write_changelog <<'E'
# Changelog

## [Unreleased]

### Fixed
- not yet

## [1.1.0] - 2027-02-01

### Added
- second feature

## [1.0.0] - 2027-01-01

### Added
- first release
E

  run "$NOTES" extract 1.1.0

  [ "$status" -eq 0 ]
  [ "$output" = "### Added
- second feature" ]
}

@test "extract fails for a version without a section" {
  write_changelog <<'E'
# Changelog

## [1.0.0] - 2027-01-01

### Added
- first release
E

  run "$NOTES" extract 2.0.0

  [ "$status" -ne 0 ]
  [[ "$output" == *"2.0.0"* ]]
}

@test "extract fails for a version section without entries" {
  write_changelog <<'E'
# Changelog

## [1.0.0] - 2027-01-01

### Added
E

  run "$NOTES" extract 1.0.0

  [ "$status" -ne 0 ]
}

@test "prepare turns Unreleased into the dated version and adds a fresh Unreleased" {
  write_changelog <<'E'
# Changelog

## [Unreleased]

### Added
- a new thing
E

  run "$NOTES" prepare 1.1.0 2027-03-04

  [ "$status" -eq 0 ]
  expected="# Changelog

## [Unreleased]

## [1.1.0] - 2027-03-04

### Added
- a new thing"
  [ "$(cat "$PROJECT/CHANGELOG.md")" = "$expected" ]
}

@test "prepare refuses an Unreleased section without entries and leaves the file unchanged" {
  write_changelog <<'E'
# Changelog

## [Unreleased]
E
  before="$(cat "$PROJECT/CHANGELOG.md")"

  run "$NOTES" prepare 1.1.0 2027-03-04

  [ "$status" -ne 0 ]
  [ "$(cat "$PROJECT/CHANGELOG.md")" = "$before" ]
}

@test "prepare refuses a version that already has a section" {
  write_changelog <<'E'
# Changelog

## [Unreleased]

### Added
- a new thing

## [1.1.0] - 2027-02-01

### Added
- old
E

  run "$NOTES" prepare 1.1.0 2027-03-04

  [ "$status" -ne 0 ]
  [[ "$output" == *"1.1.0"* ]]
}

@test "check with a version accepts an existing version section when Unreleased is empty" {
  write_changelog <<'E'
# Changelog

## [Unreleased]

## [1.1.0] - 2027-03-04

### Added
- a new thing
E

  run "$NOTES" check 1.1.0

  [ "$status" -eq 0 ]
}

@test "check with a version rejects when neither Unreleased nor that version has entries" {
  write_changelog <<'E'
# Changelog

## [Unreleased]

## [1.0.0] - 2027-01-01

### Added
- first release
E

  run "$NOTES" check 1.1.0

  [ "$status" -ne 0 ]
}
