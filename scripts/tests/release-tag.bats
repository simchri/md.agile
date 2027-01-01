#!/usr/bin/env bats
# Tests for scripts/release-tag.sh (run locally by `make release`): notes
# commit, tag and push, against a throwaway repo with a local bare remote.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"
  TAG="$REPO_ROOT/scripts/release-tag.sh"

  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
  export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com

  ORIGIN="$BATS_TEST_TMPDIR/origin.git"
  git init -q --bare "$ORIGIN"
  PROJECT="$BATS_TEST_TMPDIR/project"
  git init -q -b main "$PROJECT"
  printf '[workspace.package]\nversion = "1.0.0"\n' > "$PROJECT/Cargo.toml"
  printf '# Changelog\n\n## [Unreleased]\n\n### Added\n- first release\n' > "$PROJECT/CHANGELOG.md"
  git -C "$PROJECT" add -A
  git -C "$PROJECT" commit -q -m initial
  git -C "$PROJECT" remote add origin "$ORIGIN"
  git -C "$PROJECT" push -q origin main

  export MDAGILE_ROOT="$PROJECT"
}

@test "the notes commit and the tag are pushed" {
  run "$TAG"

  [ "$status" -eq 0 ]
  tagged="$(git -C "$ORIGIN" rev-parse 'v1.0.0^{commit}')"
  [ "$tagged" = "$(git -C "$ORIGIN" rev-parse main)" ]
}

@test "the tagged commit contains the dated version section" {
  run "$TAG"

  [ "$status" -eq 0 ]
  git -C "$ORIGIN" show 'v1.0.0:CHANGELOG.md' | grep -q '^## \[1.0.0\] - '
}

@test "refuses when the tag already exists and changes nothing" {
  git -C "$PROJECT" tag v1.0.0

  run "$TAG"

  [ "$status" -ne 0 ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
  grep -q 'Unreleased' "$PROJECT/CHANGELOG.md"
}

@test "refuses without release notes and creates nothing" {
  printf '# Changelog\n\n## [Unreleased]\n' > "$PROJECT/CHANGELOG.md"
  git -C "$PROJECT" commit -q -am empty-notes
  git -C "$PROJECT" push -q origin main

  run "$TAG"

  [ "$status" -ne 0 ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
}

@test "refuses when main moved on origin since checkout and pushes no tag" {
  other="$BATS_TEST_TMPDIR/other"
  git clone -q -b main "$ORIGIN" "$other"
  git -C "$other" commit -q --allow-empty -m "someone else"
  git -C "$other" push -q origin main

  run "$TAG"

  [ "$status" -ne 0 ]
  [[ "$output" == *"origin/main"* ]]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
  grep -q 'Unreleased' "$PROJECT/CHANGELOG.md"
}

@test "a rejected push leaves no tag behind, locally or on origin" {
  printf '#!/bin/sh\nexit 1\n' > "$ORIGIN/hooks/pre-receive"
  chmod +x "$ORIGIN/hooks/pre-receive"

  run "$TAG"

  [ "$status" -ne 0 ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
  [ -z "$(git -C "$PROJECT" tag --list)" ]
}

@test "after a rejected push nothing is left over and the release can be re-run" {
  printf '#!/bin/sh\nexit 1\n' > "$ORIGIN/hooks/pre-receive"
  chmod +x "$ORIGIN/hooks/pre-receive"
  run "$TAG"
  [ "$status" -ne 0 ]
  rm "$ORIGIN/hooks/pre-receive"
  [ -z "$(git -C "$PROJECT" status --porcelain)" ]

  run "$TAG"

  [ "$status" -eq 0 ]
  git -C "$ORIGIN" rev-parse --verify -q refs/tags/v1.0.0 > /dev/null
  [ "$(grep -c '^## \[1.0.0\]' "$PROJECT/CHANGELOG.md")" -eq 1 ]
}

@test "notes already prepared by an earlier release attempt are reused without a new commit" {
  printf '# Changelog\n\n## [Unreleased]\n\n## [1.0.0] - 2027-01-01\n\n### Added\n- first release\n' > "$PROJECT/CHANGELOG.md"
  git -C "$PROJECT" commit -q -am "Release notes"
  git -C "$PROJECT" push -q origin main
  head_before="$(git -C "$PROJECT" rev-parse HEAD)"

  run "$TAG"

  [ "$status" -eq 0 ]
  [ "$(git -C "$ORIGIN" rev-parse 'v1.0.0^{commit}')" = "$head_before" ]
}
