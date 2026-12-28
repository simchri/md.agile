#!/usr/bin/env bash
# Updates the pinned base image digests: the Rust image in docker/Dockerfile
# and the Node image in docker/Dockerfile.vscode.
# Requires: docker
set -euo pipefail

DOCKER_DIR="$(cd "$(dirname "$0")/../../docker" && pwd)"

# <Dockerfile> <repository as used in FROM> <tag to pin the digest of>
UPDATES=(
    "Dockerfile rustlang/rust nightly-trixie-slim"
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
