# SysPet — your computer has feelings

A small system-monitoring tool that turns the health of **your own machine**
into a creature that lives on a web page: happy when healthy, tired under CPU
load, hungry when the disk fills, feverish when hot, scared on security
events, worried when the brain predicts trouble, asleep when idle.

Creature: **Bomboclat, a teddy bear.** TODO team: confirm the name + sketch
is registered with your TA in Stage 1 (first come, first served — if another
team took it, you must change it). Teddy faces live in `web/app.js` (`FACES`).

## Team (3 members) — fill in!

| Part | Owner | Branch |
|---|---|---|
| Senses (collector) | TODO name A | `senses` |
| Face & skeleton (web + compose + README) | TODO name B | `face` |
| Brain (prediction) | TODO name C | `brain` |
| Guard dog (protection) | TODO name C (team of 3: one member owns two) | `guard-dog` |

Faces drawn by: happy+tired = A · hungry+feverish+sleeping = B ·
scared+worried+haunted (bonus) = C. *(Every member must draw ≥1 face.)*

## What you need

- **Ubuntu / Kali / VM, or WSL2 Ubuntu on Windows** — the project reads Linux
  `/proc`, `/sys`, `df`, `ss`, `sensors`. On Windows, install **Docker Desktop**
  (with the WSL2 backend) and run *everything below inside the Ubuntu (WSL)
  terminal*, from a folder inside WSL (e.g. `~/syspet`), not from `C:\...`.
- **Docker Engine / Desktop + Compose v2** — check: `docker compose version`
- **Git + a GitHub/GitLab account** — one branch per part, PRs into `main`
- **VS Code** (open the WSL folder) and a **web browser**
- Optional: `lm-sensors` on the host for a real temperature reading
  (`sudo sensors-detect`, then `sensors`). In a VM/WSL there may be no
  sensor — the pet then uses its documented CPU fallback for Feverish.

## Run it (clean machine = the demo)

```bash
cd ~/syspet
docker compose up --build        # collector + brain + guard + web
# open http://localhost:8080     (report: http://localhost:8080/report.html)
docker compose logs -f collector brain guard
```

Stop with `Ctrl-C`, then `docker compose down`. Add `-v` to also delete the
recorded history volume (fresh start / new guard baseline).

Without Docker (quick script test on Linux): `RUN_ONCE=1 ./collector/collect.sh`
writes one sample; `HISTORY_FILE=... RUN_ONCE=1 ./brain/brain.sh` prints a prediction.

## Demo: make the pet change mood live

```bash
# Tired/feverish: burn CPU on the host (same shell) for ~30 s
yes > /dev/null &  sleep 30  ;  kill %1
# Scared: edit the watched file and wait ~15 s for the guard dog
echo "tampered" >> guard/watched-demo.txt
# Hungry (careful, then delete): disk +1G
fallocate -l 1G big.tmp        # delete it right after: rm big.tmp
```

For the stress diary also record memory pressure (open many browser tabs).
Evidence (commands, times, screenshots with username+hostname, matching
`history.csv` lines) goes in `evidence/stress-diary/` — see its README.

## Layout

```
collector/collect.sh   brain/brain.sh   guard/guard.sh   web/ (index, report)
docker-compose.yml     DESIGN.md        AI_LOG.md       evidence/
```

Shared files (Docker volume `petdata`, served read-only to the web page):
`history.csv` · `alerts.log` · `prediction.json` · `security.json/log`.

## Grading reminders (brief sections 5–8)

- Git: ≥15 meaningful commits over ≥3 weeks, branch per part, PR reviews.
  One huge commit at the end loses the Git marks. Don't backdate — start now.
- `AI_LOG.md`: log every AI use honestly; rewrite it in your own words.
- Discussion (13/20): demo `docker compose up` + live mood change, a small
  live change from the TA, and explain-a-line for *every* part by *every* member.
- Deadline Week 14. No discussion = zero.
