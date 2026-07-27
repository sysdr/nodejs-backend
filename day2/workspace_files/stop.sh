#!/bin/bash
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo -e "${YELLOW}--- Stopping Day 2 Services ---${NC}"

# Stop Node.js server
if [ -f "$PROJECT_DIR/.server.pid" ]; then
  PID=$(cat "$PROJECT_DIR/.server.pid")
  if kill -0 "$PID" 2>/dev/null; then
    echo -e "${YELLOW}Stopping Node.js server (PID: $PID)...${NC}"
    kill "$PID" 2>/dev/null || true
    sleep 2
  fi
  rm -f "$PROJECT_DIR/.server.pid"
fi

# Kill any remaining processes on port 3000
if lsof -i :3000 -t >/dev/null 2>&1; then
  echo -e "${YELLOW}Killing remaining processes on port 3000...${NC}"
  lsof -i :3000 -t 2>/dev/null | xargs -r kill 2>/dev/null || true
  sleep 1
fi

# Stop PostgreSQL container
if docker ps --format '{{.Names}}' | grep -q "postgres_db"; then
  echo -e "${YELLOW}Stopping PostgreSQL container...${NC}"
  docker stop postgres_db > /dev/null
fi

echo -e "${GREEN}All services stopped.${NC}"
