#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VERSION=$(tr -d '[:space:]' < "$ROOT/UPSTREAM_VERSION")
RUNTIME="$ROOT/runtime"
APP_DIR="$RUNTIME/plane-app"
BASE_URL="https://github.com/makeplane/plane/releases/download/$VERSION"

if [[ "$VERSION" != "v1.4.1" ]]; then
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
    466b2e0d6137f72b577e10bd8af20a1f5c11268fc1294445fed7571c99d40031
download_verified docker-compose.yml "$APP_DIR/docker-compose.yaml" \
    bcac86dbcb5f24f264bbeed638ac67e26b2d0b3e7ed3fc47af1737354aea36f1

if [[ ! -f "$APP_DIR/plane.env" ]]; then
    download_verified variables.env "$APP_DIR/plane.env" \
        64db1740913f288d6c6af9f4824c020cde139591ac7dd555b02836dca86a1e06
else
    echo "preserved: runtime/plane-app/plane.env"
fi

chmod 0755 "$RUNTIME/setup.sh"
echo "Plane $VERSION release assets are ready."
