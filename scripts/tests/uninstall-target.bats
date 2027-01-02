#!/usr/bin/env bats

@test "make uninstall needs no build and invokes the host uninstall script" {
  REPO_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/../.." && pwd)"

  run make --no-print-directory -C "$REPO_ROOT" -n uninstall

  [ "$status" -eq 0 ]
  [ "$output" = "bash scripts/uninstall.sh" ]
}
