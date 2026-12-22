#!/usr/bin/env bash

set -u
ROOT="$(cd "$(dirname "$0")" && pwd)"
export DATA_DIR="${DATA_DIR:-$ROOT/data}"
INTERVAL="${INTERVAL:-5}"
GUARD_EVERY="${GUARD_EVERY:-15}"
mkdir -p "$DATA_DIR"
cd "$ROOT"

collector_loop() {
  local hist="$DATA_DIR/history.csv" line
  local header="timestamp,cpu_percent,ram_percent,disk_percent,load_1m,open_connections,temp_c,users"
  [ -s "$hist" ] || echo "$header" > "$hist"
  local idle=0
  while true; do
    if line="$(bash collector/collect.sh 2>>"$DATA_DIR/collector.err")" && [ -n "$line" ]; then
      echo "$line" >> "$hist"
      echo "$line"
      if echo "$line" | awk -F, '{exit !($2+0 < 5 && $5+0 < 0.5)}'; then idle=$((idle + INTERVAL)); else idle=0; fi
      echo "$line" | awk -F, -v idle="$idle" -v host="$(hostname)" -v ncpu="$(nproc)" -v epoch="$(date +%s)" '{
        t = ($7 == "NA" || $7 == "") ? -1 : int($7); iso = $1; sub(/T/, " ", iso)
        printf "{\"epoch\":%s,\"iso\":\"%s\",\"hostname\":\"%s\",\"cpu_percent\":%s,\"load1\":%s,\"mem_percent\":%s,\"disk_percent\":%s,\"temp_c\":%d,\"net_down_kbps\":0,\"net_up_kbps\":0,\"zombies\":0,\"ncpu\":%s,\"idle_seconds\":%d}\n", epoch, iso, host, $2, $5, $3, $4, t, ncpu, idle
      }' > "$DATA_DIR/.state.tmp" && mv "$DATA_DIR/.state.tmp" "$DATA_DIR/state.json"
      echo "$line" | awk -F, -v now="$(date '+%Y-%m-%d %H:%M:%S')" '
        $2+0 >= 70 {print now " TIRED cpu_percent=" $2 " load_1m=" $5}
        $4+0 >= 85 {print now " HUNGRY disk_percent=" $4}
        $3+0 >= 90 {print now " MEM ram_percent=" $3}' >> "$DATA_DIR/alerts.log"
    fi
    sleep "$INTERVAL"
  done
}

guard_loop() {
  export GUARD_ALERTS_LOG="$DATA_DIR/guard_alerts.log"
  export GUARD_HISTORY_FILE="$DATA_DIR/guard_history.csv"
  export GUARD_BASELINE_FILE="$DATA_DIR/guard_baseline.sha256"
  export GUARD_PORTS_BASELINE="$DATA_DIR/guard_ports.baseline"
  local sec="$DATA_DIR/security.json" out sig last="" reason now
  [ -f "$sec" ] || printf '{"epoch":0,"iso":"","reason":"no guard event yet"}\n' > "$sec"
  while true; do
    out="$(bash guard/guard.sh 2>/dev/null | grep '\] \[WARN\] ' | grep -v 'NO_FILES')"
    sig="$(printf '%s\n' "$out" | sed 's/^\[[^]]*\] //')"
    if [ -n "$sig" ] && [ "$sig" != "$last" ]; then
      reason="$(printf '%s\n' "$sig" | head -n 1 | sed 's/^\[WARN\] //; s/["\\]/ /g')"
      now="$(date '+%Y-%m-%d %H:%M:%S')"
      printf '{"epoch":%s,"iso":"%s","reason":"%s"}\n' "$(date +%s)" "$now" "$reason" > "$sec.tmp"
      mv "$sec.tmp" "$sec"
      printf '%s SCARED GUARD %s\n' "$now" "$reason" >> "$DATA_DIR/alerts.log"
      echo "GUARD EVENT: $reason"
    fi
    last="$sig"
    sleep "$GUARD_EVERY"
  done
}

start_one() {
  local name="$1" log="$2"; shift 2
  if [ -f "$DATA_DIR/.pid-$name" ] && kill -0 "$(cat "$DATA_DIR/.pid-$name")" 2>/dev/null; then
    echo "$name already running"
  else
    nohup "$@" > "$DATA_DIR/$log" 2>&1 &
    printf '%s' "$!" > "$DATA_DIR/.pid-$name"
    echo "$name started (log: data/$log)"
  fi
}

case "${1:-up}" in
  up)
    start_one web       web.log       python3 "$ROOT/web/server.py"
    sleep 1
    start_one collector collector.log bash "$0" _collector
    start_one brain     brain.log     env INTERVAL=30 bash "$ROOT/brain/run_brain.sh" "$DATA_DIR/history.csv" "$DATA_DIR/prediction.json"
    start_one guard     guard.log     bash "$0" _guard
    echo "Open http://localhost:8080   (report: /report.html, logs: tail -f data/*.log)"
    ;;
  stop)
    for n in web collector brain guard; do
      f="$DATA_DIR/.pid-$n"
      [ -f "$f" ] && kill "$(cat "$f")" 2>/dev/null && echo "$n stopped"; rm -f "$f"
    done
    ;;
  status)
    for n in web collector brain guard; do
      f="$DATA_DIR/.pid-$n"
      if [ -f "$f" ] && kill -0 "$(cat "$f")" 2>/dev/null; then echo "$n RUNNING"; else echo "$n stopped"; fi
    done
    ;;
  _collector) collector_loop ;;
  _guard)     guard_loop ;;
  *) echo "usage: $0 [up|stop|status]"; exit 1 ;;
esac
