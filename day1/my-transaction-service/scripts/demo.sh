#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${PORT:-3000}"
BASE="http://127.0.0.1:${PORT}"

echo "=== Demo: driving Transaction API metrics ==="

if ! curl -sf "${BASE}/health" >/dev/null; then
  echo "Service not up — starting..."
  "${ROOT}/scripts/start.sh"
fi

echo "1) Valid transactions"
for payload in \
  '{"amount":100.50,"currency":"USD","description":"Groceries purchase"}' \
  '{"amount":42.00,"currency":"EUR","description":"Coffee and pastry"}' \
  '{"amount":999.99,"currency":"GBP","description":"Laptop accessories"}'
do
  RESP="$(curl -sf -X POST -H 'Content-Type: application/json' -d "${payload}" \
    "${BASE}/transactions")"
  echo "${RESP}"
  echo "${RESP}" | grep -q '"id"'
done

echo "2) Invalid inputs (expect 400)"
curl -s -o /dev/null -w "bad amount -> %{http_code}\n" -X POST \
  -H 'Content-Type: application/json' \
  -d '{"amount":"nope","currency":"USD","description":"Failed test"}' \
  "${BASE}/transactions"
curl -s -o /dev/null -w "bad currency -> %{http_code}\n" -X POST \
  -H 'Content-Type: application/json' \
  -d '{"amount":50,"currency":"US","description":"Failed test"}' \
  "${BASE}/transactions"
curl -s -o /dev/null -w "short desc -> %{http_code}\n" -X POST \
  -H 'Content-Type: application/json' \
  -d '{"amount":10,"currency":"USD","description":"x"}' \
  "${BASE}/transactions"

echo "3) Metrics snapshot"
METRICS="$(curl -sf "${BASE}/metrics")"
echo "${METRICS}" | python3 -c '
import json, sys
m = json.load(sys.stdin)
checks = [
  ("requestsTotal", m.get("requestsTotal", 0) > 0),
  ("transactionsAccepted", m.get("transactionsAccepted", 0) > 0),
  ("transactionsRejected", m.get("transactionsRejected", 0) > 0),
  ("totalAmountAccepted", m.get("totalAmountAccepted", 0) > 0),
  ("lastAmount", m.get("lastAmount", 0) > 0),
  ("lastCurrency", bool(m.get("lastCurrency"))),
  ("lastTransactionId", bool(m.get("lastTransactionId"))),
]
failed = False
for name, ok in checks:
    mark = "OK" if ok else "FAIL"
    print(f"  [{mark}] {name}={m.get(name)}")
    if not ok:
        failed = True
if failed:
    sys.exit(1)
print("Demo OK — dashboard metrics are non-zero.")
'

echo "Dashboard: ${BASE}/dashboard.html"
