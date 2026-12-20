#!/usr/bin/env bash
set -u

GUARD_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASELINE_FILE="${GUARD_BASELINE_FILE:-$GUARD_DIR/baseline.sha256}"
ALERTS_LOG="${GUARD_ALERTS_LOG:-$GUARD_DIR/alerts.log}"
HISTORY_FILE="${GUARD_HISTORY_FILE:-$GUARD_DIR/history.csv}"

DEFAULT_ETC_FILES=(
  /etc/passwd
  /etc/group
  /etc/hosts
  /etc/resolv.conf
  /etc/crontab
  /etc/sudoers
  /etc/ssh/sshd_config
  /etc/login.defs
  /etc/nsswitch.conf
)

reset_baseline=0
if [[ "${1:-}" == "--reset-baseline" || "${GUARD_RESET_BASELINE:-0}" == "1" ]]; then
  reset_baseline=1
fi

mkdir -p "$(dirname "$BASELINE_FILE")" "$(dirname "$ALERTS_LOG")" "$(dirname "$HISTORY_FILE")"
touch "$ALERTS_LOG"

watch_files=()
if [[ -n "${GUARD_WATCH_FILES:-}" ]]; then
  read -r -a candidates <<< "$GUARD_WATCH_FILES"
else
  candidates=("${DEFAULT_ETC_FILES[@]}")
fi

for path in "${candidates[@]}"; do
  if [[ -f "$path" && -r "$path" ]]; then
    watch_files+=("$path")
  fi
done

ts_iso="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
ts_epoch="$(date +%s)"

emit_alert() {
  local severity="$1" code="$2" msg="$3"
  local line="[$ts_iso] [$severity] $code: $msg"
  printf '%s\n' "$line" | tee -a "$ALERTS_LOG"
}

if [[ "${#watch_files[@]}" -eq 0 ]]; then
  emit_alert "WARN" "NO_FILES" "No readable /etc security or config files found to monitor"
  exit 0
fi

if [[ "$reset_baseline" -eq 1 || ! -f "$BASELINE_FILE" ]]; then
  sha256sum "${watch_files[@]}" > "$BASELINE_FILE" 2>/dev/null
  exit 0
fi

mismatch_output="$(sha256sum -c "$BASELINE_FILE" 2>/dev/null | awk -F: '/FAILED$/ {print $1}')"

if [[ -n "$mismatch_output" ]]; then
  changed_list="$(printf '%s ' $mismatch_output)"
  emit_alert "WARN" "FILE_CHANGE" "Modified /etc config/security file(s): $changed_list"

  if [[ ! -f "$HISTORY_FILE" ]]; then
    printf 'timestamp_epoch,timestamp_iso,source,mood,alert_count\n' > "$HISTORY_FILE"
  fi
  alert_count="$(printf '%s\n' "$mismatch_output" | wc -l)"
  printf '%s,%s,guard,Scared,%d\n' "$ts_epoch" "$ts_iso" "$alert_count" >> "$HISTORY_FILE"
fi

# Optional failed-login check (disabled by default; enable with GUARD_CHECK_LOGINS=1)
if [[ "${GUARD_CHECK_LOGINS:-1}" == "1" ]]; then
  AUTH_LOG="${GUARD_AUTH_LOG:-/var/log/auth.log}"
  login_hits=0
  if [[ -r "$AUTH_LOG" ]]; then
    login_hits="$(grep -ciE 'failed password|authentication failure|invalid user' "$AUTH_LOG" 2>/dev/null || true)"
  elif command -v journalctl >/dev/null 2>&1; then
    login_hits="$(journalctl -u ssh -u sshd --since "1 hour ago" 2>/dev/null | grep -ciE 'failed|invalid user' || true)"
  fi
  if [[ "${login_hits:-0}" -gt 0 ]]; then
    emit_alert "WARN" "FAILED_LOGIN" "Detected $login_hits failed login indicator(s) in $AUTH_LOG"
    if [[ ! -f "$HISTORY_FILE" ]]; then
      printf 'timestamp_epoch,timestamp_iso,source,mood,alert_count\n' > "$HISTORY_FILE"
    fi
    printf '%s,%s,guard,Scared,%d\n' "$ts_epoch" "$ts_iso" "$login_hits" >> "$HISTORY_FILE"
  fi
fi

# Optional listening-port check (disabled by default; enable with GUARD_CHECK_PORTS=1)
if [[ "${GUARD_CHECK_PORTS:-1}" == "1" ]]; then
  PORTS_BASELINE="${GUARD_PORTS_BASELINE:-$GUARD_DIR/ports.baseline}"
  ports_snapshot=""
  if command -v ss >/dev/null 2>&1; then
    ports_snapshot="$(ss -tuln 2>/dev/null | awk 'NR>1 {print $1, $5}' | sort -u)"
  elif command -v netstat >/dev/null 2>&1; then
    ports_snapshot="$(netstat -tuln 2>/dev/null | awk 'NR>2 {print $1, $4}' | sort -u)"
  fi

  if [[ -n "$ports_snapshot" ]]; then
    if [[ ! -f "$PORTS_BASELINE" || "$reset_baseline" -eq 1 ]]; then
      printf '%s\n' "$ports_snapshot" > "$PORTS_BASELINE"
    else
      new_ports="$(comm -13 "$PORTS_BASELINE" <(printf '%s\n' "$ports_snapshot") || true)"
      if [[ -n "$new_ports" ]]; then
        port_count="$(printf '%s\n' "$new_ports" | wc -l)"
        emit_alert "WARN" "OPEN_PORT" "New listening socket(s): $(printf '%s; ' $new_ports)"
        if [[ ! -f "$HISTORY_FILE" ]]; then
          printf 'timestamp_epoch,timestamp_iso,source,mood,alert_count\n' > "$HISTORY_FILE"
        fi
        printf '%s,%s,guard,Scared,%d\n' "$ts_epoch" "$ts_iso" "$port_count" >> "$HISTORY_FILE"
      fi
    fi
  fi
fi

# Optional high-CPU check (disabled by default; enable with GUARD_CHECK_CPU=1)
if [[ "${GUARD_CHECK_CPU:-1}" == "1" ]]; then
  CPU_THRESHOLD="${GUARD_CPU_THRESHOLD:-80}"
  high_cpu_procs="$(ps -eo pid,pcpu,comm --no-headers 2>/dev/null | awk -v thresh="$CPU_THRESHOLD" '$2+0 >= thresh {print $1":"$3"("$2"%)"}')"
  if [[ -n "$high_cpu_procs" ]]; then
    cpu_count="$(printf '%s\n' "$high_cpu_procs" | wc -l)"
    emit_alert "WARN" "HIGH_CPU" "Process(es) at or above ${CPU_THRESHOLD}% CPU: $(printf '%s ' $high_cpu_procs)"
    if [[ ! -f "$HISTORY_FILE" ]]; then
      printf 'timestamp_epoch,timestamp_iso,source,mood,alert_count\n' > "$HISTORY_FILE"
    fi
    printf '%s,%s,guard,Scared,%d\n' "$ts_epoch" "$ts_iso" "$cpu_count" >> "$HISTORY_FILE"
  fi
fi
