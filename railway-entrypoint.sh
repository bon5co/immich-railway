#!/usr/bin/env bash
# Railway boot wrapper for Immich.
#
# Order matters (the AzuraCast rule): the public port must never serve a request
# against an unclaimed instance. So Immich binds loopback, we seed/rotate the
# admin over 127.0.0.1, and only then does nginx open $PORT.
set -euo pipefail

# --- refuse to boot without an admin password -------------------------------
if [ -z "${IMMICH_ADMIN_PASSWORD:-}" ]; then
  echo "[railway] FATAL: IMMICH_ADMIN_PASSWORD is not set. Refusing to boot an anonymously-claimable instance." >&2
  exit 1
fi
export IMMICH_ADMIN_EMAIL="${IMMICH_ADMIN_EMAIL:-admin@localhost}"
export IMMICH_ADMIN_NAME="${IMMICH_ADMIN_NAME:-Admin}"

# --- pin Immich to loopback; nginx owns the public port ---------------------
export IMMICH_MEDIA_LOCATION="${IMMICH_MEDIA_LOCATION:-/data}"
export IMMICH_HOST=127.0.0.1
export IMMICH_PORT=2283
INTERNAL="http://127.0.0.1:2283"
NODE_MODULES=/usr/src/app/server/node_modules

# --- start Immich (upstream boot: migrations, mimalloc, workers) ------------
/usr/src/app/server/bin/start.sh &
IMMICH_PID=$!

echo "[railway] waiting for Immich to answer on ${INTERNAL} ..."
ready=""
for _ in $(seq 1 150); do
  if curl -fsS "${INTERNAL}/api/server/ping" 2>/dev/null | grep -q pong; then
    ready=1; break
  fi
  if ! kill -0 "${IMMICH_PID}" 2>/dev/null; then
    echo "[railway] FATAL: Immich exited during boot." >&2
    wait "${IMMICH_PID}" || true
    exit 1
  fi
  sleep 2
done
if [ -z "${ready}" ]; then
  echo "[railway] FATAL: Immich did not become ready in time." >&2
  exit 1
fi

# --- seed admin on first boot, rotate password on every later boot ----------
BODY=$(NODE_PATH="${NODE_MODULES}" node -e 'process.stdout.write(JSON.stringify({email:process.env.IMMICH_ADMIN_EMAIL,password:process.env.IMMICH_ADMIN_PASSWORD,name:process.env.IMMICH_ADMIN_NAME}))')
CODE=$(curl -s -o /tmp/admin-signup.json -w '%{http_code}' \
  -X POST "${INTERNAL}/api/auth/admin-sign-up" \
  -H 'Content-Type: application/json' -d "${BODY}")

case "${CODE}" in
  201)
    echo "[railway] admin created: ${IMMICH_ADMIN_EMAIL}" ;;
  400)
    echo "[railway] admin already exists; re-applying password (redeploy = reset)"
    NODE_PATH="${NODE_MODULES}" node /usr/local/bin/rotate-admin.cjs ;;
  *)
    echo "[railway] FATAL: admin-sign-up returned ${CODE}: $(cat /tmp/admin-signup.json)" >&2
    exit 1 ;;
esac

# --- open the public port via nginx -----------------------------------------
LISTEN_PORT="${PORT:-8080}"
sed "s/__PORT__/${LISTEN_PORT}/" /etc/nginx/railway.conf.template > /etc/nginx/nginx.conf
echo "[railway] starting nginx on :${LISTEN_PORT} -> ${INTERNAL}"
nginx -g 'daemon off;' &
NGINX_PID=$!

# If either process dies, exit non-zero so Railway restarts (ON_FAILURE).
wait -n "${IMMICH_PID}" "${NGINX_PID}"
STATUS=$?
echo "[railway] a child process exited (status ${STATUS}); shutting down" >&2
kill "${IMMICH_PID}" "${NGINX_PID}" 2>/dev/null || true
exit "${STATUS}"
