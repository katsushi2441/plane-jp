#!/usr/bin/env bash
# Database (pg_dump, consistent while running), attachments, and plane.env.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
umask 077
DEST="$APP_DIR/backup/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$DEST"

pg pg_dump -w -Fc "$DB_NAME" < /dev/null > "$DEST/database.dump"
dc exec -T plane-db pg_restore --list < "$DEST/database.dump" > /dev/null
dc cp plane-minio:/export "$DEST/export" > /dev/null 2>&1
tar -C "$DEST/export" -czf "$DEST/uploads.tar.gz" .
rm -rf "$DEST/export"
tar -tzf "$DEST/uploads.tar.gz" > /dev/null
cp "$PLANE_ENV" "$DEST/plane.env"
env_value APP_RELEASE > "$DEST/VERSION"
(cd "$DEST" && sha256sum database.dump uploads.tar.gz plane.env VERSION > SHA256SUMS)

echo "Backup completed: $DEST"
echo "plane.env contains secrets. Encrypt the folder before copying it to another server."
