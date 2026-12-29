#!/usr/bin/env bash
# Queries latest versions from crates.io and updates pinned cargo tool
# versions in docker/Dockerfile and docker/Dockerfile.release.
# Requires: curl, python3
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DOCKERFILE="$SCRIPT_DIR/../../docker/Dockerfile"
DOCKERFILES=("$DOCKERFILE" "$SCRIPT_DIR/../../docker/Dockerfile.release")

# Extract tool names from cargo install / cargo binstall lines
mapfile -t PACKAGES < <(
    grep -E 'cargo (install|binstall) ' "$DOCKERFILE" \
    | sed -E 's/.*cargo (install|binstall) ([a-zA-Z0-9_-]+).*/\2/'
)

if [[ ${#PACKAGES[@]} -eq 0 ]]; then
    echo "No cargo tools found in $DOCKERFILE" >&2
    exit 1
fi

echo "Packages: ${PACKAGES[*]}"

for pkg in "${PACKAGES[@]}"; do
    VERSION=$(curl -fsSL \
        -H "User-Agent: mdagile-dockerfile-updater" \
        "https://crates.io/api/v1/crates/${pkg}" \
        | python3 -c "import sys,json; print(json.load(sys.stdin)['crate']['newest_version'])")
    if [[ -z "$VERSION" ]]; then
        echo "  WARNING: could not determine latest version for $pkg — skipping"
        continue
    fi
    echo "  $pkg = $VERSION"
    # Handle both pinned (@old) and unpinned; standardise on @version syntax
    # Use # as delimiter to avoid conflict with | used as ERE alternation operator
    sed -i -E \
        "s#(cargo (install|binstall) ${pkg})(@[^[:space:]]+)?#\1@${VERSION}#" \
        "${DOCKERFILES[@]}"
done

echo "Done."
