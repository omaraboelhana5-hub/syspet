# booom — SysPet, all parts merged

| Part | Folder | Taken from |
|---|---|---|
| Face / web | `web/` | local `C:\Study\projects\syspet\web` |
| Brain | `brain/` | GitHub `omaraboelhana5-hub/syspet`, branch `brain` |
| Senses (collector) | `collector/` | GitHub `omaraboelhana5-hub/syspet`, branch `main` (senses merged) |
| Guard dog | `guard/` | GitHub `omaraboelhana5-hub/syspet`, branch `guard-dog` |

## Run (Ubuntu / WSL terminal)

```bash
cd /mnt/c/Study/projects/booom
./run.sh          # start collector, brain, guard and web
./run.sh status   # what is running
./run.sh stop     # stop everything
```

Open http://localhost:8080 (hourly report: http://localhost:8080/report.html).
All runtime files go to `data/` (git-ignored).

## How the parts connect

```
collector/collect.sh  --(every 5 s, run.sh)-->  data/history.csv  --> brain/run_brain.sh (30 s) --> data/prediction.json
guard/guard.sh        --(every 15 s, run.sh)--> data/security.json + data/alerts.log
web/server.py serves web/ and data/  --> the page polls every 2 s
```

`data/history.csv` uses the senses format:
`timestamp,cpu_percent,ram_percent,disk_percent,load_1m,open_connections,temp_c,users`

## Changes made while merging

- `collector/collect.sh`: one-line CPU fix. When the CPU is fully idle, `top`
  prints `ni,100.0 id` with no space, so `$8` was the text `id,` and the CPU
  showed 100%. This was bug story #2 in the senses notes. It now splits on commas.
- `brain/` is the GitHub version, unchanged. `run.sh` runs
  `brain/run_brain.sh data/history.csv data/prediction.json`. It writes
  `"mood"` (worried / fine / learning), and the page and the widget accept that.
- `web/app.js`, `web/report.js`: `normalizeRow()` maps the senses names onto the
  face's names (`ram_percent` to `mem_percent`, `load_1m` to `load1`,
  `temp_c=NA` to -1, ISO time to epoch). Idle time for the Sleeping mood is
  computed from the trailing quiet rows. Network and zombies show `n/a`
  because the senses CSV has no such columns.
- `run.sh` (new): loops the one-shot senses collector and guard scripts and
  writes threshold alerts. A guard warning that differs from the previous
  run becomes a Scared event in `data/security.json`. The guard's baselines
  live in `data/`, because the ones committed in `guard/` came from a
  teammate's machine.

The guard and senses scripts are otherwise unchanged from GitHub.

## Page and widget stay in sync

- The page (`web/app.js` `publishMood`) POSTs the mood it shows, demo
  buttons included, to `/mood` every 2 s. `web/server.py` saves it as
  `data/mood.json`.
- The widget (`widget/Bomboclat/Bomboclat.ini` `[MeasureSync]`) shows that
  mood. When the page has been closed for more than 10 s, the server returns
  `"none"` and the widget uses its own rules.
- `run.sh` also writes `data/state.json` (the latest numbers) for the widget.
- Widget fix: `IfMatchedAction` was a typo for `IfMatchAction`, so the
  widget could never show Worried.
- Install or update the widget: double-click `widget\INSTALL-WINDOWS.bat`.

## Bonus features (web/app.js)

- **Sound when the mood changes.** A short tune plays when the real mood
  changes: rising for good moods, falling for bad ones. Demo buttons play
  the same tune. The page has a 🔊/🔇 toggle, and the browser remembers the choice.
  Browsers only allow sound after one click on the page.
- **Reacts to the time of day** (`timeOfDay()`): night 23–05, morning 05–12,
  afternoon 12–18, evening 18–23.
  - The page background changes, and goes dark at night.
  - The greeting line and the Happy sentence change.
  - At night the pet falls asleep after 30 s of quiet (`NIGHT_SLEEP_AFTER_SEC`)
    instead of 120 s. The widget follows this through the mood sync.
