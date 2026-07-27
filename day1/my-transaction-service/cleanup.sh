#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Project root: ${ROOT}"

echo "==> Stopping local service scripts (if present)"
if [[ -x "${ROOT}/scripts/stop.sh" ]]; then
  "${ROOT}/scripts/stop.sh" || true
fi

echo "==> Killing common local dev listeners (best-effort)"
if command -v lsof >/dev/null 2>&1; then
  for p in 3000 3001 8000 8080 9090; do
    PIDS="$(lsof -tiTCP:"${p}" -sTCP:LISTEN 2>/dev/null || true)"
    if [[ -n "${PIDS}" ]]; then
      kill ${PIDS} 2>/dev/null || true
      sleep 1
      kill -9 ${PIDS} 2>/dev/null || true
      echo "Stopped listeners on port ${p}: ${PIDS}"
    fi
  done
fi

echo "==> Stopping and removing Docker containers"
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  CONTAINERS="$(docker ps -aq)"
  if [[ -n "${CONTAINERS}" ]]; then
    docker stop ${CONTAINERS} >/dev/null 2>&1 || true
    docker rm -f ${CONTAINERS} >/dev/null 2>&1 || true
    echo "Removed containers: ${CONTAINERS}"
  else
    echo "No Docker containers found."
  fi

  echo "==> Pruning unused Docker resources (containers, images, networks, cache, volumes)"
  docker system prune -a --volumes -f >/dev/null 2>&1 || true
else
  echo "Docker not available or not running; skipping Docker cleanup."
fi

echo "==> Removing dependency/cache/temp artifacts inside project"
find "${ROOT}" -type d \( \
  -name node_modules -o \
  -name venv -o \
  -name .venv -o \
  -name .pytest_cache -o \
  -name __pycache__ -o \
  -name .mypy_cache -o \
  -name .ruff_cache -o \
  -name .cache \
\) -prune -exec rm -rf {} + 2>/dev/null || true

find "${ROOT}" -type f \( -name "*.pyc" -o -name "*.pyo" \) -delete 2>/dev/null || true

echo "==> Removing Istio-related files/directories inside project"
find "${ROOT}" -iname "*istio*" -exec rm -rf {} + 2>/dev/null || true

echo "==> Cleanup done."
