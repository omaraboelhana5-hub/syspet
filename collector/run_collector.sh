#!/usr/bin/env bash
set -euo pipefail

OUT="collector/metrics.csv"

# Write CSV header once if the file doesn't exist yet
if [ ! -f "$OUT" ]; then
  echo "timestamp,cpu_percent,ram_percent,disk_percent,load_1m,open_connections,temp_c,users" > "$OUT"
fi

echo "Logging metrics to $OUT every 5 seconds (press Ctrl+C to stop)..."
while true; do
  ./collector/collect.sh | tee -a "$OUT"
  sleep 5
done
