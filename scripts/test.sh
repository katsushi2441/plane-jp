#!/usr/bin/env bash
set -euo pipefail

# Runs in a temporary copy, so an installed runtime/ (plane.env, backups) is never touched.
SOURCE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
ROOT=$(mktemp -d)
TEST_CONFIG="$ROOT/.env.test"
trap 'rm -rf "$ROOT"' EXIT
cp -a "$SOURCE"/{bin,scripts,.env.example,UPSTREAM_VERSION} "$ROOT/"

cp "$ROOT/.env.example" "$TEST_CONFIG"
sed -i \
    -e 's/plane\.example\.jp/plane.test/' \
    -e 's/PLANE_SCHEME=https/PLANE_SCHEME=http/' \
    -e 's/PLANE_HTTP_PORT=80/PLANE_HTTP_PORT=18080/' \
    "$TEST_CONFIG"

"$ROOT/scripts/prepare.sh"
"$ROOT/scripts/configure.sh" "$TEST_CONFIG"
"$ROOT/scripts/verify.sh"

grep -q '^WEB_URL=http://plane.test:18080$' \
    "$ROOT/runtime/plane-app/plane.env"
grep -q '^SITE_ADDRESS=:80$' "$ROOT/runtime/plane-app/plane.env"

SECRET_BEFORE=$(sed -n 's/^SECRET_KEY=//p' "$ROOT/runtime/plane-app/plane.env")
sed -i \
    -e 's/plane\.test/plane.example.jp/' \
    -e 's/PLANE_SCHEME=http/PLANE_SCHEME=https/' \
    -e 's/PLANE_HTTP_PORT=18080/PLANE_HTTP_PORT=80/' \
    "$TEST_CONFIG"
"$ROOT/scripts/configure.sh" "$TEST_CONFIG"
"$ROOT/scripts/verify.sh"
SECRET_AFTER=$(sed -n 's/^SECRET_KEY=//p' "$ROOT/runtime/plane-app/plane.env")

[[ "$SECRET_BEFORE" == "$SECRET_AFTER" ]]
grep -q '^WEB_URL=https://plane.example.jp$' \
    "$ROOT/runtime/plane-app/plane.env"
grep -q '^SITE_ADDRESS=plane.example.jp$' \
    "$ROOT/runtime/plane-app/plane.env"
grep -q '^CERT_EMAIL=email admin@example.jp$' \
    "$ROOT/runtime/plane-app/plane.env"
echo "plane-jp integration test: OK"
