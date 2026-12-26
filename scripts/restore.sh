#!/usr/bin/env bash
# Replace the current database and attachments with a backup made by backup.sh.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
SRC=${1:-}
[[ -n "$SRC" && -f "$SRC/SHA256SUMS" ]] || { echo "Usage: ./bin/plane-jp restore <backup folder>" >&2; exit 1; }
SRC=$(cd "$SRC" && pwd)
(cd "$SRC" && sha256sum -c --quiet SHA256SUMS)
WANT=$(cat "$SRC/VERSION"); HAVE=$(env_value APP_RELEASE)
[[ "$WANT" == "$HAVE" ]] || echo "Backup is from $WANT, this kit runs $HAVE. The database is migrated on start."

echo "This deletes the current Plane data and restores: $SRC"
read -r -p "Type RESTORE to continue: " answer
[[ "$answer" == "RESTORE" ]] || { echo "Cancelled."; exit 1; }

# SECRET_KEY encrypts saved settings such as the SMTP password, so it must come from the backup.
umask 077
KEY=$(sed -n 's/^SECRET_KEY=//p' "$SRC/plane.env" | head -1)
if [[ "$KEY" != "$(env_value SECRET_KEY)" ]]; then
    cp "$PLANE_ENV" "$PLANE_ENV.bak.before-restore-$(date +%Y%m%d-%H%M%S)"
    sed -i "s|^SECRET_KEY=.*|SECRET_KEY=$KEY|" "$PLANE_ENV"
fi

dc down
dc up -d plane-db plane-minio
wait_db
pg psql -w -q -d postgres < /dev/null -v ON_ERROR_STOP=1 \
    -c "DROP DATABASE IF EXISTS \"$DB_NAME\" WITH (FORCE)" -c "CREATE DATABASE \"$DB_NAME\""
pg pg_restore -w -d "$DB_NAME" --no-owner --exit-on-error < "$SRC/database.dump"

dc stop plane-minio > /dev/null
MINIO=$(dc ps -aq plane-minio)
docker run --rm -i --volumes-from "$MINIO" postgres:15.7-alpine sh -c \
    'find /export -mindepth 1 -delete && tar -C /export -xzf -' < "$SRC/uploads.tar.gz"
echo "Data restored. Starting Plane."
"$ROOT/bin/plane-jp" start
