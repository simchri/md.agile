#!/usr/bin/env bats
# Tests for scripts/release-publish.sh (run by the release workflow on a tag):
# creates the GitHub release from the tagged checkout. It performs no git
# writes. Uses a stub `gh`.

setup() {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"
  PUBLISH="$REPO_ROOT/scripts/release-publish.sh"

  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
  export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com

  PROJECT="$BATS_TEST_TMPDIR/project"
  git init -q -b main "$PROJECT"
  printf '[workspace.package]\nversion = "1.0.0"\n' > "$PROJECT/Cargo.toml"
  printf '# Changelog\n\n## [Unreleased]\n\n## [1.0.0] - 2027-01-01\n\n### Added\n- first release\n' > "$PROJECT/CHANGELOG.md"
  mkdir "$PROJECT/dist"
  echo deb > "$PROJECT/dist/a.deb"
  echo sums > "$PROJECT/dist/SHA256SUMS"
  printf 'dist/\n' > "$PROJECT/.gitignore"
  git -C "$PROJECT" add -A
  git -C "$PROJECT" commit -q -m release
  git -C "$PROJECT" tag -a v1.0.0 -m v1.0.0

  GH_LOG="$BATS_TEST_TMPDIR/gh.log"
  GH_STUB="$BATS_TEST_TMPDIR/gh-stub.sh"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\n[ "${GH_FAIL_ON:-}" != "$1 $2" ]\n' "$GH_LOG" > "$GH_STUB"
  chmod +x "$GH_STUB"

  export MDAGILE_ROOT="$PROJECT"
  export GH="$GH_STUB"
}

@test "the github release gets the tag, the notes and every asset" {
  run "$PUBLISH"

  [ "$status" -eq 0 ]
  grep -q '^release create v1.0.0 ' "$GH_LOG"
  grep -q 'dist/a.deb' "$GH_LOG"
  grep -q 'dist/SHA256SUMS' "$GH_LOG"
  grep -q -- '--notes-file' "$GH_LOG"
}

@test "refuses when the checkout is not the tag of the Cargo.toml version" {
  git -C "$PROJECT" commit -q --allow-empty -m after-release

  run "$PUBLISH"

  [ "$status" -ne 0 ]
  [[ "$output" == *"v1.0.0"* ]]
  [ ! -e "$GH_LOG" ]
}

@test "refuses when the version has no release notes" {
  printf '# Changelog\n\n## [Unreleased]\n\n### Added\n- not released yet\n' > "$PROJECT/CHANGELOG.md"
  git -C "$PROJECT" commit -q -am no-section
  git -C "$PROJECT" tag -f -a v1.0.0 -m v1.0.0

  run "$PUBLISH"

  [ "$status" -ne 0 ]
  [ ! -e "$GH_LOG" ]
}

@test "refuses when there are no assets in dist/" {
  rm -r "$PROJECT/dist"

  run "$PUBLISH"

  [ "$status" -ne 0 ]
  [ ! -e "$GH_LOG" ]
}

@test "a failed release creation deletes the partial release and keeps the tag" {
  GH_FAIL_ON="release create" run "$PUBLISH"

  [ "$status" -ne 0 ]
  grep -q '^release delete v1.0.0 --yes$' "$GH_LOG"
  git -C "$PROJECT" rev-parse --verify -q refs/tags/v1.0.0 > /dev/null
}
