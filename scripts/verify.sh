#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
APP_DIR="$ROOT/runtime/plane-app"
COMPOSE_FILE="$APP_DIR/docker-compose.yaml"
PLANE_ENV="$APP_DIR/plane.env"
RUNNING=false
[[ "${1:-}" == "--running" ]] && RUNNING=true

for file in "$COMPOSE_FILE" "$PLANE_ENV"; do
    [[ -f "$file" ]] || { echo "Missing: $file" >&2; exit 1; }
done

python3 - "$PLANE_ENV" "$(tr -d '[:space:]' < "$ROOT/UPSTREAM_VERSION")" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
expected_release = sys.argv[2]
values = {}
for line in path.read_text(encoding="utf-8").splitlines():
    if line and not line.lstrip().startswith("#") and "=" in line:
        key, value = line.split("=", 1)
        values[key] = value

required = [
    "APP_DOMAIN", "APP_RELEASE", "WEB_URL", "CORS_ALLOWED_ORIGINS",
    "POSTGRES_PASSWORD", "DATABASE_URL", "RABBITMQ_PASSWORD", "AMQP_URL",
    "AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY", "SECRET_KEY",
    "LIVE_SERVER_SECRET_KEY",
]
missing = [key for key in required if not values.get(key)]
if missing:
    raise SystemExit("Missing required Plane values: " + ", ".join(missing))
if values["APP_RELEASE"] != expected_release:
    raise SystemExit(
        f"APP_RELEASE must be {expected_release}, got {values['APP_RELEASE']}"
    )
insecure = {
    "plane", "access-key", "secret-key", "change-this-key-on-deployment"
}
for key in (
    "POSTGRES_PASSWORD", "RABBITMQ_PASSWORD", "AWS_ACCESS_KEY_ID",
    "AWS_SECRET_ACCESS_KEY", "SECRET_KEY", "LIVE_SERVER_SECRET_KEY",
):
    if values[key] in insecure:
        raise SystemExit(f"Insecure default remains in {key}")
print("configuration: OK")
print("public URL:", values["WEB_URL"])
PY

if docker compose version >/dev/null 2>&1; then
    docker compose -f "$COMPOSE_FILE" --env-file "$PLANE_ENV" config --quiet
elif command -v docker-compose >/dev/null 2>&1; then
    docker-compose -f "$COMPOSE_FILE" --env-file "$PLANE_ENV" config --quiet
else
    echo "Docker Compose is not installed; Compose validation skipped." >&2
    exit 1
fi
echo "docker compose config: OK"

if $RUNNING; then
    URL=$(sed -n 's/^WEB_URL=//p' "$PLANE_ENV" | head -1)
    STATUS=$(curl --location --silent --show-error --output /dev/null \
        --write-out '%{http_code}' --max-time 20 "$URL/")
    case "$STATUS" in
        200|301|302|303|307|308) echo "public HTTP check: OK ($STATUS $URL/)" ;;
        *) echo "Public HTTP check failed: $STATUS $URL/" >&2; exit 1 ;;
    esac
fi
