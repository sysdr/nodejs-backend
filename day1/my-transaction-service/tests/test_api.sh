#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${PORT:-3000}"
BASE="http://127.0.0.1:${PORT}"
STARTED_BY_TEST=0

cleanup() {
  if [[ "${STARTED_BY_TEST}" -eq 1 ]]; then
    "${ROOT}/scripts/stop.sh" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

if ! curl -sf "${BASE}/health" >/dev/null 2>&1; then
  "${ROOT}/scripts/start.sh"
  STARTED_BY_TEST=1
fi

echo "TEST health"
curl -sf "${BASE}/health" | grep -q '"status":"ok\|"status": "ok"'

echo "TEST valid transaction -> 200 + id"
RESP="$(curl -sf -X POST -H 'Content-Type: application/json' \
  -d '{"amount":100.5,"currency":"USD","description":"Groceries purchase"}' \
  "${BASE}/transactions")"
echo "${RESP}" | grep -q '"id"'
echo "${RESP}" | grep -q 'PENDING'

echo "TEST invalid amount -> 400"
CODE="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' \
  -d '{"amount":"x","currency":"USD","description":"Failed test"}' \
  "${BASE}/transactions")"
[[ "${CODE}" == "400" ]]

echo "TEST invalid currency -> 400"
CODE="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' \
  -d '{"amount":50,"currency":"US","description":"Failed test"}' \
  "${BASE}/transactions")"
[[ "${CODE}" == "400" ]]

echo "TEST metrics endpoint non-empty"
curl -sf "${BASE}/metrics" | python3 -c 'import json,sys; m=json.load(sys.stdin); assert "transactionsAccepted" in m'

echo "TEST dashboard HTML"
curl -sf "${BASE}/dashboard.html" | grep -q 'transactionsAccepted'

echo "All tests passed."
