#!/usr/bin/env bash
# Queries candidate apt package versions from each Dockerfile's base image
# and updates the pinned versions in docker/Dockerfile, docker/Dockerfile.vscode
# and docker/Dockerfile.release.
# Requires: docker
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

update_dockerfile() {
    local dockerfile="$1"

    # Extract package names from the apt-get install block in the Dockerfile
    local -a packages
    mapfile -t packages < <(awk '
        /apt-get install/ { in_block=1; next }
        in_block && /^[[:space:]]*&&/ { in_block = 0; next }
        in_block {
            cont = /\\[[:space:]]*$/
            sub(/=.*/, "")
            sub(/\\[[:space:]]*$/, "")
            gsub(/^[[:space:]]+|[[:space:]]+$/, "")
            if (length > 0) print
            if (!cont) in_block = 0
        }
    ' "$dockerfile")

    local image
    image=$(awk '/^FROM /{print $2}' "$dockerfile")
    echo "Dockerfile: $dockerfile"
    echo "Base image: $image"
    echo "Packages: ${packages[*]}"
    echo "Fetching package versions..."

    local policy
    policy=$(docker run --rm --entrypoint bash "$image" -c \
        "apt-get update -qq && apt-cache policy ${packages[*]}")

    local pkg version pkg_re
    for pkg in "${packages[@]}"; do
        version=$(printf '%s\n' "$policy" | \
            awk -v p="${pkg}:" '$0 == p { found=1 } found && /Candidate:/ { print $2; found=0; exit }')
        if [[ -z "$version" || "$version" == "(none)" ]]; then
            echo "  WARNING: no candidate found for $pkg — skipping"
            continue
        fi
        echo "  $pkg = $version"
        # Escape ERE special chars in package name (e.g. + in g++)
        pkg_re=$(printf '%s' "$pkg" | sed 's/[+*.^$[\]()|?{}\\]/\\&/g')
        # Replace: <spaces><pkg>(=<old-version>)?(<trailing: space+backslash or empty>)
        sed -i -E \
            "s|^([[:space:]]+)${pkg_re}(=[^[:space:]\\\\]*)?([[:space:]]*\\\\?)$|\1${pkg}=${version}\3|" \
            "$dockerfile"
    done
}

if [[ $# -gt 0 ]]; then
    # Optional: only update the given Dockerfiles.
    for f in "$@"; do update_dockerfile "$f"; done
    echo "Done."
    exit 0
fi

update_dockerfile "$SCRIPT_DIR/../../docker/Dockerfile"
update_dockerfile "$SCRIPT_DIR/../../docker/Dockerfile.vscode"
update_dockerfile "$SCRIPT_DIR/../../docker/Dockerfile.release"

echo "Done."
