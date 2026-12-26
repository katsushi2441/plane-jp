#!/usr/bin/env bash
# Move an existing installation to the Plane version in UPSTREAM_VERSION.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
TARGET=$(tr -d '[:space:]' < "$ROOT/UPSTREAM_VERSION")
CURRENT=$(env_value APP_RELEASE)
if [[ "$CURRENT" == "$TARGET" ]]; then
    echo "Already on $TARGET. To move to a newer Plane, update this kit first (git pull)."
    exit 0
fi
if [[ "$(printf '%s\n%s\n' "$CURRENT" "$TARGET" | sort -V | tail -1)" != "$TARGET" ]]; then
    echo "Downgrade from $CURRENT to $TARGET is not supported." >&2
    exit 1
fi
echo "Upgrading Plane: $CURRENT -> $TARGET"
"$ROOT/scripts/backup.sh"
dc down
"$ROOT/scripts/prepare.sh"
"$ROOT/scripts/configure.sh" "$1"
"$ROOT/scripts/verify.sh"
"$ROOT/bin/plane-jp" start
