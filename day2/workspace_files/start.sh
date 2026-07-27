#!/bin/bash
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR"

echo -e "${YELLOW}--- Starting Day 2 Services ---${NC}"

# Check for duplicate Node.js server on port 3000
if lsof -i :3000 -t >/dev/null 2>&1; then
  EXISTING_PID=$(lsof -i :3000 -t 2>/dev/null | head -1)
  echo -e "${YELLOW}Port 3000 already in use by PID $EXISTING_PID. Killing it...${NC}"
  kill "$EXISTING_PID" 2>/dev/null || true
  sleep 2
fi

# Ensure PostgreSQL container is running
if docker ps --format '{{.Names}}' | grep -q "postgres_db"; then
  echo -e "${GREEN}PostgreSQL container already running.${NC}"
elif docker ps -a --format '{{.Names}}' | grep -q "postgres_db"; then
  echo -e "${YELLOW}Starting existing PostgreSQL container...${NC}"
  docker start postgres_db > /dev/null
  sleep 5
else
  echo -e "${RED}PostgreSQL container not found. Run setup.sh first.${NC}"
  exit 1
fi

# Start Node.js server
echo -e "${GREEN}Starting Node.js server...${NC}"
cd "$PROJECT_DIR"
node src/server.js &
NODE_PID=$!
echo $NODE_PID > "$PROJECT_DIR/.server.pid"
sleep 3

if kill -0 "$NODE_PID" 2>/dev/null; then
  echo -e "${GREEN}Server running on http://localhost:3000 (PID: $NODE_PID)${NC}"
  echo -e "${GREEN}Dashboard: http://localhost:3000/${NC}"
  echo -e "${GREEN}Metrics:   http://localhost:3000/metrics${NC}"
else
  echo -e "${RED}Server failed to start.${NC}"
  exit 1
fi
