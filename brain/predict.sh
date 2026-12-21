#!/bin/bash
# SysPet brain
# step 1: learn what "normal" CPU is (average of ALL history)
# step 2: what is CPU doing NOW (average of the last WINDOW readings)

HISTORY="${1:-collector/metrics.csv}"
WINDOW="${WINDOW:-120}"     # 120 readings x 5 s = last 10 minutes

awk -F',' -v W="$WINDOW" '
NR > 1 {
    count = count + 1
    total = total + $2
    cpu[count] = $2          # remember every reading, numbered 1, 2, 3...
}
END {
    print "Normal CPU:", total / count, "%"

    start = count - W + 1    # first reading inside the window
    if (start < 1) start = 1 # not enough history yet? use all of it

    for (i = start; i <= count; i++) recent = recent + cpu[i]
    print "CPU now (last", count - start + 1, "readings):", recent / (count - start + 1), "%"
}
' "$HISTORY"
