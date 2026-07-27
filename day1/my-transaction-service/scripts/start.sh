#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${PORT:-3000}"
PID_FILE="${ROOT}/.server_pid"
LOG_FILE="${ROOT}/tmp/server.log"

mkdir -p "${ROOT}/tmp"
cd "${ROOT}"

# Kill any stale listeners on the port (avoid duplicates)
if command -v lsof >/dev/null 2>&1; then
  PIDS="$(lsof -tiTCP:"${PORT}" -sTCP:LISTEN 2>/dev/null || true)"
  if [[ -n "${PIDS}" ]]; then
    echo "Port ${PORT} in use — stopping PID(s): ${PIDS}"
    kill ${PIDS} 2>/dev/null || true
    sleep 1
    kill -9 ${PIDS} 2>/dev/null || true
  fi
elif command -v fuser >/dev/null 2>&1; then
  fuser -k "${PORT}/tcp" 2>/dev/null || true
fi

if [[ -f "${PID_FILE}" ]]; then
  OLD="$(cat "${PID_FILE}" || true)"
  if [[ -n "${OLD}" ]] && kill -0 "${OLD}" 2>/dev/null; then
    kill "${OLD}" 2>/dev/null || true
    sleep 1
  fi
  rm -f "${PID_FILE}"
fi

if [[ ! -d "${ROOT}/node_modules/express" ]]; then
  echo "Installing dependencies..."
  npm install --no-fund --no-audit
fi

echo "Starting Transaction API on 127.0.0.1:${PORT}..."
nohup node "${ROOT}/src/server.js" > "${LOG_FILE}" 2>&1 &
echo $! > "${PID_FILE}"
echo "PID $(cat "${PID_FILE}")  log: ${LOG_FILE}"

# Wait until healthy
for i in $(seq 1 30); do
  if curl -sf "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then
    echo "Ready: http://127.0.0.1:${PORT}/  (dashboard)"
    echo "       http://127.0.0.1:${PORT}/metrics"
    exit 0
  fi
  sleep 0.3
done

echo "ERROR: server did not become healthy. Last log:"
tail -n 40 "${LOG_FILE}" || true
exit 1
