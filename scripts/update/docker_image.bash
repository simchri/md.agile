#!/usr/bin/env bash
# Updates the pinned base image digests: the Rust image in docker/Dockerfile
# and the Node image in docker/Dockerfile.vscode, and the Ubuntu 22.04 image in
# docker/Dockerfile.release. Also keeps the pinned Rust nightly toolchain of
# docker/Dockerfile.release in sync with the one shipped in the Rust image.
# Requires: docker
set -euo pipefail

DOCKER_DIR="$(cd "$(dirname "$0")/../../docker" && pwd)"

# <Dockerfile> <repository as used in FROM> <tag to pin the digest of>
UPDATES=(
    "Dockerfile rustlang/rust nightly-trixie-slim"
    "Dockerfile.vscode node 22-trixie-slim"
    "Dockerfile.release ubuntu 22.04"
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

# The release image installs the same nightly via rustup; derive its name from
# the freshly pulled Rust image so both images always build with one compiler.
toolchain=$(docker run --rm --entrypoint rustup "rustlang/rust:nightly-trixie-slim" show active-toolchain | awk '{print $1}' | sed -E 's/-x86_64-unknown-linux-gnu$//')
if [[ ! "$toolchain" =~ ^nightly-[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    echo "Error: could not determine the Rust toolchain of the Rust image (got '$toolchain')" >&2
    exit 1
fi
sed -i -E "s|--default-toolchain nightly-[0-9-]+|--default-toolchain ${toolchain}|" "$DOCKER_DIR/Dockerfile.release"
echo "Release image toolchain: $toolchain"
