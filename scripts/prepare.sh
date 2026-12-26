#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=$(tr -d '[:space:]' < "$ROOT/UPSTREAM_VERSION")
RUNTIME="$ROOT/runtime"
APP_DIR="$RUNTIME/plane-app"
BASE_URL="https://github.com/makeplane/plane/releases/download/$VERSION"

if [[ "$VERSION" != "v1.5.3" ]]; then
    echo "Unsupported Plane version: $VERSION" >&2
    echo "Review and add release digests before changing UPSTREAM_VERSION." >&2
    exit 1
fi

mkdir -p "$APP_DIR"

download_verified() {
    local asset=$1 destination=$2 expected=$3
    local temporary="${destination}.download"

    if [[ -f "$destination" ]] && echo "$expected  $destination" | sha256sum -c --status; then
        echo "verified: ${destination#$ROOT/}"
        return
    fi

    curl --fail --location --silent --show-error \
        "$BASE_URL/$asset" -o "$temporary"
    echo "$expected  $temporary" | sha256sum -c --status || {
        rm -f "$temporary"
        echo "Checksum mismatch: $asset" >&2
        exit 1
    }
    mv "$temporary" "$destination"
    echo "downloaded and verified: ${destination#$ROOT/}"
}

download_verified setup.sh "$RUNTIME/setup.sh" \
    5bb9492d885c1db049b42557caf3a01b3aad25fbc6a475beeed2b1d387809434
download_verified docker-compose.yml "$APP_DIR/docker-compose.yaml" \
    866ac92af108b258d18566b544078ea1bf4a2a4a1e1444e5e9e51f5401b6d024

# The template is kept next to plane.env so that new variables can be merged on upgrade.
download_verified variables.env "$APP_DIR/variables.env" \
    03936d14d0955629b1e6d45f44f5b7e67a06e489d212d567ba48998ba726c91f
if [[ ! -f "$APP_DIR/plane.env" ]]; then
    (umask 077; cp "$APP_DIR/variables.env" "$APP_DIR/plane.env")
else
    echo "preserved: runtime/plane-app/plane.env"
fi

chmod 0755 "$RUNTIME/setup.sh"
echo "Plane $VERSION release assets are ready."
