#!/usr/bin/env bash
# Updates Rust dependencies to latest compatible versions (respecting
# semver constraints in Cargo.toml) and rewrites Cargo.lock.
# Requires: docker (UID and USER exported, as by the Makefile)
set -euo pipefail

REPO="$(cd "$(dirname "$0")/../.." && pwd)"

cd "$REPO"
docker compose run --rm -T build-container -c "cargo update"
