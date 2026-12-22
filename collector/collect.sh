#!/usr/bin/env bash
set -euo pipefail

TIMESTAMP=$(date +"%Y-%m-%dT%H:%M:%S")
CPU=$(top -bn1 | awk -F',' '/Cpu\(s\)/ {for (i=1;i<=NF;i++) if ($i ~ / id/) {v=$i; gsub(/[^0-9.]/,"",v); printf "%.1f", 100 - v}}')
RAM=$(free | awk '/Mem:/ {printf "%.1f", ($3/$2)*100}')
DISK=$(df -P / | awk 'NR==2 {gsub("%",""); print $5}')
LOAD1=$(awk '{print $1}' /proc/loadavg)
CONNS=$(ss -tunH | wc -l)

if command -v sensors >/dev/null 2>&1; then
  TEMP=$(sensors 2>/dev/null | awk '/°C/ {gsub(/[+°C]/,"",$2); print $2; exit}')
  TEMP=${TEMP:-NA}
elif [ -r /sys/class/thermal/thermal_zone0/temp ]; then
  TEMP=$(awk '{printf "%.1f", $1/1000}' /sys/class/thermal/thermal_zone0/temp)
else
  TEMP="NA"
fi

USERS=$(who | wc -l)

echo "${TIMESTAMP},${CPU},${RAM},${DISK},${LOAD1},${CONNS},${TEMP},${USERS}"
