#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
CONFIG_FILE=${1:-$ROOT/.env}
PLANE_ENV="$ROOT/runtime/plane-app/plane.env"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "Configuration not found: $CONFIG_FILE" >&2
    echo "Run: cp .env.example .env" >&2
    exit 1
fi
if [[ ! -f "$PLANE_ENV" ]]; then
    echo "Plane environment not found. Run: ./scripts/prepare.sh" >&2
    exit 1
fi

set -a
# shellcheck disable=SC1090
source "$CONFIG_FILE"
set +a

: "${PLANE_DOMAIN:?PLANE_DOMAIN is required}"
: "${PLANE_SCHEME:?PLANE_SCHEME is required}"
: "${PLANE_HTTP_PORT:?PLANE_HTTP_PORT is required}"
: "${PLANE_HTTPS_PORT:?PLANE_HTTPS_PORT is required}"

if [[ "$PLANE_DOMAIN" == *://* || "$PLANE_DOMAIN" == */* || "$PLANE_DOMAIN" == *:* ]]; then
    echo "PLANE_DOMAIN must be a hostname without scheme, port or path. Set the port with PLANE_HTTP_PORT or PLANE_HTTPS_PORT." >&2
    exit 1
fi
if [[ "$PLANE_SCHEME" != "http" && "$PLANE_SCHEME" != "https" ]]; then
    echo "PLANE_SCHEME must be http or https." >&2
    exit 1
fi
if [[ "$PLANE_SCHEME" == "https" && -z "${PLANE_CERT_EMAIL:-}" ]]; then
    echo "PLANE_CERT_EMAIL is required for HTTPS." >&2
    exit 1
fi

export PLANE_DOMAIN PLANE_SCHEME PLANE_HTTP_PORT PLANE_HTTPS_PORT
export PLANE_CERT_EMAIL=${PLANE_CERT_EMAIL:-}
export PLANE_RELEASE=$(tr -d '[:space:]' < "$ROOT/UPSTREAM_VERSION")
export PLANE_ENV

python3 - <<'PY'
import os
import secrets
import shutil
from datetime import datetime
from pathlib import Path

path = Path(os.environ["PLANE_ENV"])
lines = path.read_text(encoding="utf-8").splitlines()

values = {}
for line in lines:
    if line and not line.lstrip().startswith("#") and "=" in line:
        key, value = line.split("=", 1)
        values[key] = value

# Variables added by newer Plane releases are appended with their upstream defaults.
template = path.with_name("variables.env")
if template.is_file():
    for line in template.read_text(encoding="utf-8").splitlines():
        if line and not line.lstrip().startswith("#") and "=" in line:
            key, value = line.split("=", 1)
            if key not in values:
                values[key] = value
                lines.append(line)
                print(f"New variable added: {key}")

def retained_secret(key, insecure):
    value = values.get(key, "")
    if value and value not in insecure:
        return value
    return secrets.token_hex(24)

domain = os.environ["PLANE_DOMAIN"]
scheme = os.environ["PLANE_SCHEME"]
http_port = os.environ["PLANE_HTTP_PORT"]
https_port = os.environ["PLANE_HTTPS_PORT"]
default_port = "443" if scheme == "https" else "80"
selected_port = https_port if scheme == "https" else http_port
port_suffix = "" if selected_port == default_port else f":{selected_port}"
base_url = f"{scheme}://{domain}{port_suffix}"

postgres_password = retained_secret("POSTGRES_PASSWORD", {"plane"})
rabbit_password = retained_secret("RABBITMQ_PASSWORD", {"plane"})
minio_user = retained_secret("AWS_ACCESS_KEY_ID", {"access-key"})
minio_password = retained_secret("AWS_SECRET_ACCESS_KEY", {"secret-key"})
secret_key = retained_secret("SECRET_KEY", {"change-this-key-on-deployment"})
live_secret = retained_secret(
    "LIVE_SERVER_SECRET_KEY", {"change-this-key-on-deployment"}
)

updates = {
    "APP_DOMAIN": domain,
    "APP_RELEASE": os.environ["PLANE_RELEASE"],
    "LISTEN_HTTP_PORT": http_port,
    "LISTEN_HTTPS_PORT": https_port,
    "WEB_URL": base_url,
    "CORS_ALLOWED_ORIGINS": base_url,
    "POSTGRES_PASSWORD": postgres_password,
    "DATABASE_URL": (
        f"postgresql://plane:{postgres_password}@plane-db:5432/plane"
    ),
    "RABBITMQ_PASSWORD": rabbit_password,
    "AMQP_URL": f"amqp://plane:{rabbit_password}@plane-mq:5672/plane",
    "AWS_ACCESS_KEY_ID": minio_user,
    "AWS_SECRET_ACCESS_KEY": minio_password,
    "SECRET_KEY": secret_key,
    "LIVE_SERVER_SECRET_KEY": live_secret,
    "SITE_ADDRESS": domain if scheme == "https" else ":80",
    "CERT_EMAIL": (
        f"email {os.environ['PLANE_CERT_EMAIL']}" if scheme == "https" else ""
    ),
}

stamp = datetime.now().strftime("%Y%m%d-%H%M%S-%f")
backup = path.with_name(f"plane.env.bak.plane-jp-{stamp}")
shutil.copy2(path, backup)
backup.chmod(0o600)

written = set()
output = []
for line in lines:
    if line and not line.lstrip().startswith("#") and "=" in line:
        key = line.split("=", 1)[0]
        if key in updates:
            output.append(f"{key}={updates[key]}")
            written.add(key)
            continue
    output.append(line)

for key, value in updates.items():
    if key not in written:
        output.append(f"{key}={value}")

path.write_text("\n".join(output) + "\n", encoding="utf-8")
path.chmod(0o600)
print(f"Configured Plane for {base_url}")
print(f"Backup created: {backup.name}")
PY
