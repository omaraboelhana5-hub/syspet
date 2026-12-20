# HANDOFF.md — read this first in a new chat

Context summary from the previous session, so a fresh chat can continue seamlessly.
Update this file as things change. (Written 2026-12-20.)

## What this is
**SysPet** — Operating Systems team project (AASTMT). A Linux system monitor
turned into a pet on a web page. 20 marks total; 13 in a live discussion
(demo 3, live-change 5, explain-a-line 5), 7 submission. Deadline Week 14.

## Creature
**Bomboclat, a teddy bear** — round ears `(o)(o)`, muzzle `\_o_/`.
All 8 faces in `web/app.js` (`FACES`): happy, tired, hungry, feverish,
scared, worried, sleeping, haunted (bonus). Still TODO for the team:
register name+sketch with the TA; every member re-draws/claims ≥1 face.

## Code locations (important!)
- Working copy: **WSL `~/syspet`** (`\\wsl.localhost\Ubuntu\home\moussa\syspet`)
- Mirror/source: `C:\Users\moust\OneDrive\Documents\Default Project\syspet`
- Edit/run in WSL. Windows copy is only the source mirror.

## Architecture (4 Docker services, shared `petdata` volume)
- `collector/collect.sh` — senses: CPU/mem/disk/load/temp/net/zombies from
  `/proc`,`/sys`,`df` → `history.csv` every 5 s + `alerts.log`.
  Thresholds: tired cpu≥70 or load>ncpu; hungry disk≥85; mem warn≥90;
  feverish temp≥75 (or cpu≥90 if no sensor); haunted zombies≥5.
- `brain/brain.sh` — awk trend: pred = recent + (recent−older)×6 (30 min)
  → `prediction.json`; Worried when preds cross cpu70/disk85/mem90.
- `guard/guard.sh` — guard dog: failed logins, port changes, unknown
  high-CPU process, `sha256sum` watched files → `security.json`.
  Non-root, read-only, cap_drop ALL. Scared = event <60 s ago.
- `web/` — nginx + `app.js`: live page at http://localhost:8080,
  `report.html` hourly chart, `decideMood()` priority:
  scared>feverish>hungry>haunted>tired>worried>sleeping( idle≥120s)>happy.
  **Demo mood buttons** (Auto + 8 moods): force face 30 s, then auto-resume.

## How to run
Docker Desktop running → Ubuntu terminal →
```
cd ~/syspet
docker compose up --build   # -now just `up` is enough unless code changed
```
Browser: http://localhost:8080 (report: /report.html)
Stop: Ctrl+C, `docker compose down`, `exit`; PowerShell: `wsl --shutdown`.
Live-change favourites: `INTERVAL` in collect.sh; `SLEEP_AFTER_SEC` in app.js.

## Demos
```
for i in $(seq 1 $(nproc)); do yes > /dev/null & done   # 16 cores! then: killall yes
echo tampered >> ~/syspet/guard/watched-demo.txt         # → Scared after ~15 s
```

## Bugs already fixed (good bug-story material — see git log)
1. Missing `web/data/` dir → nested volume mountpoint failed (`.gitkeep` fix).
2. CRLF shebangs `bash\r` from Windows → `.gitattributes` forces LF.
3. `cap_drop: [ALL]` blocked volume writes → collector/brain run as uid 65534.
4. Container ID as hostname → read host `/hostroot/etc/hostname`.
5. Unclosed `/*` comment + `set()` TDZ bug in app.js (both fixed/tested).

## Verified working
All containers Up; history/prediction served over HTTP; CPU hit 99.9% under
stress; guard tamper event fired; brain calm/worried correct; 11/11 mood
tests pass; page + buttons tested live in browser.

## Still TODO (team — graded, cannot be faked)
- 3 members' names + part owners in README (team of 3: sensed/face/brain+guard)
- Register Bomboclat with TA; faces claimed per member
- Stress diary: 3 experiments × every member, screenshots w/ `whoami && hostname`
- 3 real bug stories + decisions.md in own words (`evidence/`)
- GitHub repo **created 2026-12-21**: private `moustafasasa/syspet`
  (https://github.com/moustafasasa/syspet), all 5 branches pushed
  (`main,senses,face,brain,guard-dog`), `origin` set. Still TODO: real
  per-feature PRs over ≥3 weeks (brief needs ≥15 commits) — invite
  teammates as collaborators, they clone + work on their own branch.
- Rewrite `AI_LOG.md` in own words (AI use is logged, must be honest)

## Gotchas
- `wsl`, `docker` commands: PowerShell vs Ubuntu terminal — don't mix.
- `vmmemWSL` in Task Manager = the Linux VM; can't End Task (Access denied) —
  shut down via compose down + `wsl --shutdown` in PowerShell.
- TEMP "no sensor" and DISK 1% are normal under WSL2/Docker.
- Python on host is 3.13 (`python`, not `python3`); Node v24 present.
