#!/bin/bash
# SysPet brain - step 1: learn what "normal" CPU is

HISTORY="${1:-collector/metrics.csv}"

awk -F',' '
NR > 1 {
    total = total + $2
    count = count + 1
}
END {
    print "Normal CPU:", total / count, "%"
}
' "$HISTORY"

