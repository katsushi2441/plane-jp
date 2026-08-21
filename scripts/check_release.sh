#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
EXPECTED=$(tr -d '[:space:]' < "$ROOT/UPSTREAM_VERSION")
LATEST=$(curl --fail --location --silent --show-error \
    https://api.github.com/repos/makeplane/plane/releases/latest \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["tag_name"])')

if [[ "$LATEST" != "$EXPECTED" ]]; then
    cat >&2 <<EOF
Upgrade stopped safely.
The kit supports $EXPECTED, but the latest Plane release is $LATEST.
Update plane-jp first so that new Compose and environment changes are reviewed.
EOF
    exit 1
fi

echo "release compatibility: OK ($EXPECTED)"
