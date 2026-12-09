# DESIGN.md — Our SysPet design choices

> Stage 1: fill in the TODOs, register the creature name + sketch with your TA,
> then commit this file. You may change choices later — Git history should show why.

## A. Log format

CSV with header, one line every 5 seconds (`INTERVAL` in `collector/collect.sh`):

```
timestamp,iso,hostname,cpu_percent,load1,mem_percent,disk_percent,temp_c,net_down_kbps,net_up_kbps,zombies,ncpu,idle_seconds
```

Why CSV: the brain (`brain/brain.sh`, awk) and the web page (JavaScript) can both
read it with no extra libraries, and a human can open it in a spreadsheet.
`temp_c = -1` means "no temperature sensor visible" (common in VMs/WSL/containers).

## B. Thresholds (initial — revise from YOUR stress diary)

| Rule | Threshold | Initial reason / TODO |
|---|---|---|
| Tired | cpu >= 70% **or** load1 > ncpu | TODO: write your idle CPU here. "On <machine> idle CPU was ~X%, so 70% leaves headroom but fires during `yes` stress." |
| Hungry | disk >= 85% used | TODO: write your normal disk %. |
| Feverish | temp >= 75C, or (temp unavailable **and** cpu >= 90%) | VM/WSL often has no sensor; the CPU fallback keeps the mood demoable. TODO: confirm on your machine. |
| Haunted (bonus, extra metric) | zombies >= 5 | See D below. |
| Sleeping | cpu < 5% for 120 s (`idle_seconds`) | Long enough that a short pause doesn't sleep; short enough to demo. One-line change in `web/app.js`. |
| Scared | guard event in last 60 s | See `guard/guard.sh`. |
| Worried | brain predicts trouble in 30 min | cpu_pred >= 70, disk_pred >= 85, or mem_pred >= 90. |
| Alert (log only) | mem >= 90% | Alert line in `alerts.log`, no dedicated mood. |

Mood priority when several rules fire at once (in `web/app.js: decideMood`):
scared > feverish > hungry > haunted > tired > worried > sleeping > happy.

## C. Personality

- Creature: **Bomboclat, a teddy bear** (round ears, muzzle `\_o_/`, see the
  faces in `web/app.js`). TODO team: confirm the name + sketch is registered
  with your TA (first-come-first-served); it must not copy another team or a
  known cartoon character. Every member re-draws/claims at least one face.
- Habit: "sneezes when the network is busy" — implemented in `web/app.js`:
  shows "achoo! So much data dust in the network!" when download ≥ 1000 KB/s
  (`SNEEZE_KBPS`). TODO team: keep, or change the habit + that one line.
- Voice: each mood has its own sentence in `web/app.js` (`FACES`).

## D. Extra metric

Zombie processes (`/proc/*/status` State = Z, counted by the collector).
Bonus mood **Haunted** when zombies >= 5. Why zombies: they cost nothing to read
from `/proc`, they are a classic OS-course topic, and a student can create them
with a tiny C/bash experiment for the stress diary.

## E. Report style

`web/report.html`: summary cards (avg/max CPU, MEM, DISK for the last hour),
a canvas line chart (CPU + MEM over time, drawn in plain JS), and a 1-minute
sample table. No chart library, no framework.
