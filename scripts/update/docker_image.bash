#!/usr/bin/env bash
# Updates the pinned base image digests: the Ubuntu 22.04 image in
# docker/Dockerfile and the Node image in docker/Dockerfile.vscode. Also bumps
# the pinned Rust nightly toolchain (rustup) in docker/Dockerfile.
# Requires: docker, curl
set -euo pipefail

DOCKER_DIR="$(cd "$(dirname "$0")/../../docker" && pwd)"

# <Dockerfile> <repository as used in FROM> <tag to pin the digest of>
UPDATES=(
    "Dockerfile ubuntu 22.04"
    "Dockerfile.vscode node 22-trixie-slim"
)

for update in "${UPDATES[@]}"; do
    read -r file repo tag <<<"$update"
    image="$repo:$tag"

    echo "Pulling $image ..."
    docker pull "$image"

    digest=$(docker inspect --format='{{index .RepoDigests 0}}' "$image" | cut -d'@' -f2)
    if [[ -z "$digest" ]]; then
        echo "Error: could not determine digest for $image" >&2
        exit 1
    fi
    echo "Digest: $digest"

    sed -i -E "s|^FROM ${repo}@sha256:[a-f0-9]+|FROM ${repo}@${digest}|" "$DOCKER_DIR/$file"
    echo "Updated $file"
    grep "^FROM ${repo}@" "$DOCKER_DIR/$file"
done

# Latest nightly toolchain; the pin is a dated nightly for reproducible builds.
toolchain_date=$(curl -fsSL https://static.rust-lang.org/dist/channel-rust-nightly-date.txt)
if [[ ! "$toolchain_date" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    echo "Error: could not determine the latest Rust nightly date (got '$toolchain_date')" >&2
    exit 1
fi
sed -i -E "s|--default-toolchain nightly-[0-9-]+|--default-toolchain nightly-${toolchain_date}|" "$DOCKER_DIR/Dockerfile"
echo "Rust toolchain: nightly-$toolchain_date"
