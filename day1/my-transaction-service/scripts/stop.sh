#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${PORT:-3000}"
PID_FILE="${ROOT}/.server_pid"

echo "Stopping Transaction API..."

if [[ -f "${PID_FILE}" ]]; then
  PID="$(cat "${PID_FILE}" || true)"
  if [[ -n "${PID}" ]] && kill -0 "${PID}" 2>/dev/null; then
    kill "${PID}" 2>/dev/null || true
    sleep 1
    kill -9 "${PID}" 2>/dev/null || true
    echo "Stopped PID ${PID}"
  fi
  rm -f "${PID_FILE}"
fi

# Also clear anything still bound to the port
if command -v lsof >/dev/null 2>&1; then
  PIDS="$(lsof -tiTCP:"${PORT}" -sTCP:LISTEN 2>/dev/null || true)"
  if [[ -n "${PIDS}" ]]; then
    kill ${PIDS} 2>/dev/null || true
    sleep 1
    kill -9 ${PIDS} 2>/dev/null || true
    echo "Cleared port ${PORT} listeners: ${PIDS}"
  fi
elif command -v fuser >/dev/null 2>&1; then
  fuser -k "${PORT}/tcp" 2>/dev/null || true
fi

pkill -f "${ROOT}/src/server.js" 2>/dev/null || true
echo "Stop complete."
