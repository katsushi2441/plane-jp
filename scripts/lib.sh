# Shared by backup.sh, restore.sh and upgrade.sh
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
APP_DIR="$ROOT/runtime/plane-app"
PLANE_ENV="$APP_DIR/plane.env"
[[ -f "$APP_DIR/docker-compose.yaml" && -f "$PLANE_ENV" ]] || {
    echo "Plane is not prepared. Run: ./bin/plane-jp install" >&2; exit 1; }

dc() { docker compose -f "$APP_DIR/docker-compose.yaml" --env-file "$PLANE_ENV" "$@"; }
env_value() { sed -n "s/^$1=//p" "$PLANE_ENV" | head -1; }
DB_USER=$(env_value POSTGRES_USER); DB_USER=${DB_USER:-plane}
DB_NAME=$(env_value POSTGRES_DB); DB_NAME=${DB_NAME:-plane}

# The container sets PGHOST=plane-db, which asks for a password. Use the local socket, and never prompt (-w).
pg() { local tool=$1; shift; dc exec -T plane-db "$tool" -h /var/run/postgresql -U "$DB_USER" "$@"; }

wait_db() {
    local i
    for i in $(seq 60); do
        pg pg_isready -q -d postgres < /dev/null && return 0
        sleep 1
    done
    echo "PostgreSQL did not become ready." >&2
    return 1
}
