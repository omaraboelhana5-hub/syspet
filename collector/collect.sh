#!/usr/bin/env bash
set -euo pipefail

# 1. Timestamp (e.g. 2026-12-20T01:46:00)
TIMESTAMP=$(date +"%Y-%m-%dT%H:%M:%S")

# 2. CPU usage percentage (via top + awk)
CPU=$(top -bn1 | awk '/Cpu\(s\)/ {print 100 - $8}')

# 3. RAM usage percentage (via free + awk)
RAM=$(free | awk '/Mem:/ {printf "%.1f", ($3/$2)*100}')

# 4. Count of active TCP/UDP listening or established sockets (via ss)
CONNS=$(ss -tunH | wc -l)

# Output format: timestamp,cpu_percent,ram_percent,open_connections
echo "${TIMESTAMP},${CPU},${RAM},${CONNS}"
