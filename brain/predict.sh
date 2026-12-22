#!/bin/bash

HISTORY="${1:-collector/metrics.csv}"
OUT="${2:-brain/prediction.json}"
WINDOW="${WINDOW:-120}"
AHEAD="${AHEAD:-30}"
MIN="${MIN:-12}"

CPU_LIMIT="${CPU_LIMIT:-70}"
RAM_LIMIT="${RAM_LIMIT:-85}"
DISK_LIMIT="${DISK_LIMIT:-90}"

if [ ! -s "$HISTORY" ]; then
    echo "brain: no history at $HISTORY" >&2
    exit 1
fi

awk -F',' -v W="$WINDOW" -v AHEAD="$AHEAD" -v OUT="$OUT" -v MIN="$MIN" \
    -v cpu_lim="$CPU_LIMIT" -v ram_lim="$RAM_LIMIT" -v disk_lim="$DISK_LIMIT" '

function to_seconds(ts,   p) {
    split(substr(ts, 12, 8), p, ":")
    return p[1] * 3600 + p[2] * 60 + p[3]
}

NR == 1 {
    for (i = 1; i <= NF; i++) col[$i] = i
    next
}

{
    n = n + 1
    s = to_seconds($1)
    if (n > 1 && s < prev) day = day + 86400
    prev = s
    t[n] = s + day

    cpu[n]  = $col["cpu_percent"]
    ram[n]  = $col["ram_percent"]
    disk[n] = $col["disk_percent"]
}

END {
    if (n < MIN) {
        print "PREDICTION: learning - need " MIN " readings, have " n
        printf "{\"mood\":\"learning\",\"reason\":\"need %d readings, have %d\",\"readings\":%d,\"window\":%d}\n", MIN, n, n, n > OUT
        exit 0
    }

    start = n - W + 1
    if (start < 1) start = 1

    printf "%-5s %8s %8s %12s %10s %7s\n", "", "normal", "now", "trend/min", "in " AHEAD "m", "limit"
    check("cpu",  cpu,  cpu_lim,  "tired")
    check("ram",  ram,  ram_lim,  "tired")
    check("disk", disk, disk_lim, "hungry")

    if (worst == "") {
        mood = "fine"
        reason = "nothing is heading past its limit in the next " AHEAD " minutes"
    } else {
        mood = "worried"
    }
    print ""
    print "PREDICTION: " mood " - " reason

    printf "{\"mood\":\"%s\",\"reason\":\"%s\",\"readings\":%d,\"window\":%d}\n", \
           mood, reason, n, n - start + 1 > OUT
}

function check(name, v, limit, bad_mood,   i, k, total, recent, now, xbar, num, den, slope, future, normal) {
    for (i = 1; i <= n; i++) total = total + v[i]
    normal = total / n

    k = n - start + 1
    for (i = start; i <= n; i++) recent = recent + v[i]
    now = recent / k

    for (i = start; i <= n; i++) xbar = xbar + t[i]
    xbar = xbar / k
    for (i = start; i <= n; i++) {
        num = num + (t[i] - xbar) * (v[i] - now)
        den = den + (t[i] - xbar) * (t[i] - xbar)
    }
    slope = (den > 0) ? num / den : 0

    future = now + slope * (t[n] - xbar + AHEAD * 60)
    if (future < 0)   future = 0
    if (future > 100) future = 100

    printf "%-5s %7.1f%% %7.1f%% %+11.2f%% %9.1f%% %6d%%\n", name, normal, now, slope * 60, future, limit

    if (future >= limit && future - limit >= worst_gap) {
        worst = name
        worst_gap = future - limit
        reason = sprintf("%s rising %.2f%%/min, about %.0f%% in %d min (limit %d%%, normal %.0f%%) - pet will be %s", \
                         name, slope * 60, future, AHEAD, limit, normal, bad_mood)
    }
}
' "$HISTORY"
