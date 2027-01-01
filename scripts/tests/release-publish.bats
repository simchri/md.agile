#!/usr/bin/env bats
# Tests for scripts/release-publish.sh: notes commit, tag and GitHub release,
# against a throwaway repo with a local bare remote and a stub `gh`.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"
  PUBLISH="$REPO_ROOT/scripts/release-publish.sh"

  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
  export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com

  ORIGIN="$BATS_TEST_TMPDIR/origin.git"
  git init -q --bare "$ORIGIN"
  PROJECT="$BATS_TEST_TMPDIR/project"
  git init -q -b main "$PROJECT"
  printf '[workspace.package]\nversion = "1.0.0"\n' > "$PROJECT/Cargo.toml"
  printf '# Changelog\n\n## [Unreleased]\n\n### Added\n- first release\n' > "$PROJECT/CHANGELOG.md"
  mkdir "$PROJECT/dist"
  echo deb > "$PROJECT/dist/a.deb"
  echo sums > "$PROJECT/dist/SHA256SUMS"
  printf 'dist/\n' > "$PROJECT/.gitignore"
  git -C "$PROJECT" add -A
  git -C "$PROJECT" commit -q -m initial
  git -C "$PROJECT" remote add origin "$ORIGIN"
  git -C "$PROJECT" push -q origin main

  GH_LOG="$BATS_TEST_TMPDIR/gh.log"
  GH_STUB="$BATS_TEST_TMPDIR/gh-stub.sh"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\n[ "${GH_FAIL_ON:-}" != "$1 $2" ]\n' "$GH_LOG" > "$GH_STUB"
  chmod +x "$GH_STUB"

  export MDAGILE_ROOT="$PROJECT"
  export GH="$GH_STUB"
}

@test "publishes: the notes commit and the tag are pushed" {
  run "$PUBLISH"

  [ "$status" -eq 0 ]
  tagged="$(git -C "$ORIGIN" rev-parse 'v1.0.0^{commit}')"
  [ "$tagged" = "$(git -C "$ORIGIN" rev-parse main)" ]
}

@test "publishes: the tagged commit contains the dated version section" {
  run "$PUBLISH"

  [ "$status" -eq 0 ]
  git -C "$ORIGIN" show 'v1.0.0:CHANGELOG.md' | grep -q '^## \[1.0.0\] - '
}

@test "publishes: the github release gets the tag, the notes and every asset" {
  run "$PUBLISH"

  [ "$status" -eq 0 ]
  grep -q '^release create v1.0.0 ' "$GH_LOG"
  grep -q 'dist/a.deb' "$GH_LOG"
  grep -q 'dist/SHA256SUMS' "$GH_LOG"
  grep -q -- '--notes-file' "$GH_LOG"
}

@test "refuses when the tag already exists and changes nothing" {
  git -C "$PROJECT" tag v1.0.0

  run "$PUBLISH"

  [ "$status" -ne 0 ]
  [ ! -e "$GH_LOG" ]
  grep -q 'Unreleased' "$PROJECT/CHANGELOG.md"
}

@test "refuses without release notes and creates nothing" {
  printf '# Changelog\n\n## [Unreleased]\n' > "$PROJECT/CHANGELOG.md"
  git -C "$PROJECT" commit -q -am empty-notes
  git -C "$PROJECT" push -q origin main

  run "$PUBLISH"

  [ "$status" -ne 0 ]
  [ ! -e "$GH_LOG" ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
}

@test "refuses when there are no assets in dist/" {
  rm -r "$PROJECT/dist"

  run "$PUBLISH"

  [ "$status" -ne 0 ]
  [ ! -e "$GH_LOG" ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
}

@test "refuses when main moved on origin since checkout and pushes no tag" {
  other="$BATS_TEST_TMPDIR/other"
  git clone -q -b main "$ORIGIN" "$other"
  git -C "$other" commit -q --allow-empty -m "someone else"
  git -C "$other" push -q origin main

  run "$PUBLISH"

  [ "$status" -ne 0 ]
  [[ "$output" == *"origin/main"* ]]
  [ ! -e "$GH_LOG" ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
  grep -q 'Unreleased' "$PROJECT/CHANGELOG.md"
}

@test "a failed release creation rolls the tag back and deletes the release" {
  GH_FAIL_ON="release create" run "$PUBLISH"

  [ "$status" -ne 0 ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
  [ -z "$(git -C "$PROJECT" tag --list)" ]
  grep -q '^release delete v1.0.0 ' "$GH_LOG"
}

@test "after a rolled-back failure the release can be re-run and succeeds" {
  GH_FAIL_ON="release create" run "$PUBLISH"
  [ "$status" -ne 0 ]

  run "$PUBLISH"

  [ "$status" -eq 0 ]
  git -C "$ORIGIN" rev-parse --verify -q 'refs/tags/v1.0.0' > /dev/null
  [ "$(grep -c '^## \[1.0.0\]' "$PROJECT/CHANGELOG.md")" -eq 1 ]
  [ "$(grep -c '^release create' "$GH_LOG")" -eq 2 ]
}

@test "dry run succeeds and changes nothing: no commit, no tag, no release" {
  head_before="$(git -C "$PROJECT" rev-parse HEAD)"

  MDAGILE_DRY_RUN=1 run "$PUBLISH"

  [ "$status" -eq 0 ]
  [[ "$output" == *"dry run"* ]]
  [ "$(git -C "$PROJECT" rev-parse HEAD)" = "$head_before" ]
  [ -z "$(git -C "$ORIGIN" tag --list)" ]
  [ ! -e "$GH_LOG" ]
  grep -q 'Unreleased' "$PROJECT/CHANGELOG.md"
}

@test "dry run still fails when there are no release notes" {
  printf '# Changelog\n\n## [Unreleased]\n' > "$PROJECT/CHANGELOG.md"
  git -C "$PROJECT" commit -q -am empty-notes
  git -C "$PROJECT" push -q origin main

  MDAGILE_DRY_RUN=1 run "$PUBLISH"

  [ "$status" -ne 0 ]
}
