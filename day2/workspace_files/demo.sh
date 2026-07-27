#!/bin/bash
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'
BASE="http://localhost:3000"

echo -e "${YELLOW}=== Idempotent Writes Demo ===${NC}"

echo -e "\n${GREEN}1. Health check${NC}"
curl -s "$BASE/api/health" | python3 -m json.tool 2>/dev/null || curl -s "$BASE/api/health"

echo -e "\n${GREEN}2. Create transaction (first call)${NC}"
KEY="demo-$(date +%s)"
R1=$(curl -s -w "\n%{http_code}" -X POST -H 'Content-Type: application/json' -H "Idempotency-Key: $KEY" -d '{"amount": 99.99, "currency": "USD"}' "$BASE/api/transactions")
CODE1=$(echo "$R1" | tail -1)
BODY1=$(echo "$R1" | head -1)
echo "Status: $CODE1"
echo "$BODY1" | python3 -m json.tool 2>/dev/null || echo "$BODY1"

echo -e "\n${GREEN}3. Retry same transaction (idempotent - should return existing)${NC}"
R2=$(curl -s -w "\n%{http_code}" -X POST -H 'Content-Type: application/json' -H "Idempotency-Key: $KEY" -d '{"amount": 99.99, "currency": "USD"}' "$BASE/api/transactions")
CODE2=$(echo "$R2" | tail -1)
BODY2=$(echo "$R2" | head -1)
echo "Status: $CODE2"
echo "$BODY2" | python3 -m json.tool 2>/dev/null || echo "$BODY2"

if [ "$CODE1" = "201" ] && [ "$CODE2" = "200" ]; then
  echo -e "\n${GREEN}Idempotency verified: First=201 Created, Second=200 Existing${NC}"
else
  echo -e "\n${RED}Unexpected status codes: First=$CODE1, Second=$CODE2${NC}"
fi

echo -e "\n${GREEN}4. Create additional transactions for dashboard metrics${NC}"
for i in $(seq 1 5); do
  curl -s -X POST -H 'Content-Type: application/json' -H "Idempotency-Key: demo-batch-$(date +%s)-$i" \
    -d "{\"amount\": $((RANDOM % 500 + 10)).$((RANDOM % 99)), \"currency\": \"USD\"}" "$BASE/api/transactions" > /dev/null
  echo -e "  Transaction $i created"
  sleep 0.3
done

echo -e "\n${GREEN}5. Retry one batch transaction (idempotent hit)${NC}"
curl -s -X POST -H 'Content-Type: application/json' -H "Idempotency-Key: demo-batch-$(date +%s)-1" \
  -d '{"amount": 100, "currency": "USD"}' "$BASE/api/transactions" > /dev/null
echo -e "  Retry sent"

echo -e "\n${GREEN}6. List all transactions${NC}"
curl -s "$BASE/api/transactions" | python3 -m json.tool 2>/dev/null || curl -s "$BASE/api/transactions"

echo -e "\n${GREEN}7. Check metrics${NC}"
curl -s "$BASE/metrics" | grep -E "^(transactions_created|idempotent_hits|http_requests_total|active_db)" || true

echo -e "\n${YELLOW}=== Demo Complete ===${NC}"
echo -e "${GREEN}Dashboard: $BASE/${NC}"
