#!/bin/bash
# SysPet brain - predicts the pet's mood 30 minutes from now.
#
# step 1: NORMAL  = average of all history          (what this machine usually does)
# step 2: NOW     = average of the last WINDOW rows  (moving average, ignores spikes)
# step 3: TREND   = how fast it is rising, per minute (least-squares slope)
# step 4: FUTURE  = NOW + TREND x 30 minutes
# step 5: DECIDE  = FUTURE above the limit? -> "worried", else "fine"
#
# Usage: ./brain/predict.sh [history.csv] [prediction.json]

HISTORY="${1:-collector/metrics.csv}"
OUT="${2:-brain/prediction.json}"
WINDOW="${WINDOW:-120}"     # 120 readings x 5 s = last 10 minutes
AHEAD="${AHEAD:-30}"        # how many minutes ahead we predict
MIN="${MIN:-12}"            # need at least 12 readings (1 minute) before predicting

# Limits - TODO: replace with the numbers from our stress diary
CPU_LIMIT="${CPU_LIMIT:-70}"     # cpu_percent  -> tired
RAM_LIMIT="${RAM_LIMIT:-85}"     # ram_percent  -> tired
DISK_LIMIT="${DISK_LIMIT:-90}"   # disk_percent -> hungry

if [ ! -s "$HISTORY" ]; then
    echo "brain: no history at $HISTORY" >&2
    exit 1
fi

awk -F',' -v W="$WINDOW" -v AHEAD="$AHEAD" -v OUT="$OUT" -v MIN="$MIN" \
    -v cpu_lim="$CPU_LIMIT" -v ram_lim="$RAM_LIMIT" -v disk_lim="$DISK_LIMIT" '

# Turn "2026-12-20T23:07:09" into seconds since midnight: 23*3600 + 7*60 + 9
function to_seconds(ts,   p) {
    split(substr(ts, 12, 8), p, ":")
    return p[1] * 3600 + p[2] * 60 + p[3]
}

# Header line: find which column number each metric is in
NR == 1 {
    for (i = 1; i <= NF; i++) col[$i] = i
    next
}

# Every data line: save the time and the three metrics
{
    n = n + 1
    s = to_seconds($1)
    if (n > 1 && s < prev) day = day + 86400   # passed midnight -> add one day
    prev = s
    t[n] = s + day

    cpu[n]  = $col["cpu_percent"]
    ram[n]  = $col["ram_percent"]
    disk[n] = $col["disk_percent"]
}

END {
    # Too little data -> a single spike would look like a huge trend. Wait.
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

    # Write the result as JSON so the web page can read it
    printf "{\"mood\":\"%s\",\"reason\":\"%s\",\"readings\":%d,\"window\":%d}\n", \
           mood, reason, n, n - start + 1 > OUT
}

# Steps 1-5 for one metric
function check(name, v, limit, bad_mood,   i, k, total, recent, now, xbar, num, den, slope, future, normal) {
    # step 1: NORMAL - average of everything
    for (i = 1; i <= n; i++) total = total + v[i]
    normal = total / n

    # step 2: NOW - average of the last W readings
    k = n - start + 1
    for (i = start; i <= n; i++) recent = recent + v[i]
    now = recent / k

    # step 3: TREND - least-squares slope of value vs time (per second)
    for (i = start; i <= n; i++) xbar = xbar + t[i]
    xbar = xbar / k
    for (i = start; i <= n; i++) {
        num = num + (t[i] - xbar) * (v[i] - now)
        den = den + (t[i] - xbar) * (t[i] - xbar)
    }
    slope = (den > 0) ? num / den : 0

    # step 4: FUTURE - walk the trend line forward AHEAD minutes
    future = now + slope * (t[n] - xbar + AHEAD * 60)
    if (future < 0)   future = 0
    if (future > 100) future = 100

    printf "%-5s %7.1f%% %7.1f%% %+11.2f%% %9.1f%% %6d%%\n", name, normal, now, slope * 60, future, limit

    # step 5: DECIDE - remember the metric that goes furthest past its limit
    if (future >= limit && future - limit >= worst_gap) {
        worst = name
        worst_gap = future - limit
        reason = sprintf("%s rising %.2f%%/min, about %.0f%% in %d min (limit %d%%, normal %.0f%%) - pet will be %s", \
                         name, slope * 60, future, AHEAD, limit, normal, bad_mood)
    }
}
' "$HISTORY"
