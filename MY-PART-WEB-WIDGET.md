# My part: web/face + widget — complete guide

Owner: **web/face + widget** (see README team table — fill in your name).
Everything you need to run it, explain it line-by-line, and survive the
discussion (demo, live change, explain-a-line). Read top to bottom once,
then use the checklists.

---

## 1. What my part does (one paragraph for the demo)

My part is the **face** of SysPet: it turns the numbers written by the other
parts into Bomboclat, a teddy bear who lives on a web page (and on the
Windows desktop as a Rainmeter widget). The collector writes
`data/history.csv` + `data/state.json` + `data/alerts.log`; the brain writes
`data/prediction.json`; the guard dog writes `data/security.json`. My code
**reads those five files every 2 seconds**, decides the mood with one
priority function, and draws the face, numbers, bars, chart, prediction and
alerts. The widget reads the same files through the same server URL, so the
bear on the desktop and the bear in the browser always agree.

## 2. Files I own

| File | What it is | Lines |
|---|---|---|
| `web/index.html` | The pet page markup (ids that JS fills) | 69 |
| `web/app.js` | All live logic: poll, parse, mood, render, buttons, sound | 176 |
| `web/style.css` | All styling + 8 mood colour classes | 39 |
| `web/report.html` + `web/report.js` | "Last hour" report page | 26 + 51 |
| `web/server.py` | The web server (Python stdlib only) | 61 |
| `widget/Bomboclat/Bomboclat.ini` | Rainmeter skin: animated bear + typed mood + metrics | 327 |
| `widget/make_frames.py` | Generates the teddy frame PNGs (Pillow) | 177 |
| `widget/INSTALL-WINDOWS.bat` | Copies skin+frames to both Rainmeter folders, loads it | 26 |
| `widget/Bomboclat/frames/*.png` | Generated art (40 files: 8 moods × ~4 frames + sheets) | — |

Not mine (but I must know their outputs): `collector/collect.sh`,
`brain/brain.sh`, `guard/guard.sh`, `run.sh` (starts everything).

## 3. Apps / tools I use

| Tool | Where I use it | Why / notes |
|---|---|---|
| **Ubuntu terminal (WSL2)** | Run the stack, check logs | `./run.sh` starts collector+brain+guard+web. Web is `python3 web/server.py` (line 30 of `run.sh`). |
| **Python 3** (`python3`, stdlib only) | `web/server.py`, `widget/make_frames.py` | No pip packages for the server. Frames need Pillow: `pip install Pillow`. |
| **Browser** (Chrome/Edge) + DevTools (F12) | Open `http://localhost:8080`, inspect network/console | `fetch` polling; check `data/state.json` returns 200. |
| **VS Code** | Edit `.html/.css/.js/.py/.ini` | Open the WSL/project folder; save = live on next poll (no build). |
| **Rainmeter 5.0.1** (Windows) | Desktop widget host | Skin path on this PC: `OneDrive\Documents\Rainmeter\Skins\Bomboclat` (from `Rainmeter.ini` `SkinPath`), plus AppData copy. Manage window → Skins → Bomboclat. |
| **Git (branch `face`)** | Commit my work, PR into `main` | My branch is `face`. Commit small + often (brief: ≥15 commits/3 weeks PRs). |

## 4. How to run everything (terminal commands)

```bash
# --- Ubuntu terminal, from project root ---
cd /mnt/c/Study/projects/syspet
./run.sh                  # start collector, brain, guard, web
./run.sh status           # all four RUNNING?
tail -f data/web.log      # server log (requests are silenced; errors show)
curl -s http://localhost:8080/data/state.json   # my feed works?
```

- Page: **http://localhost:8080** · Report: **http://localhost:8080/report.html**
- Widget only works while this is running (it polls the same URL).
- Stop: `./run.sh stop`. Start again: `./run.sh`.
- Force-test the collector alone: `RUN_ONCE=1 ./collector/collect.sh`
  (writes one CSV line + `state.json`), `RUN_ONCE=1 ./brain/brain.sh` (prints prediction).

### Install / refresh the widget (Windows)

Double-click **`widget\INSTALL-WINDOWS.bat`**. It:
1. copies `Bomboclat.ini` + `frames\*.png` to **both** Rainmeter locations
   (`%APPDATA%\Rainmeter\Skins\Bomboclat` and the OneDrive `SkinPath` from
   `Rainmeter.ini` — copying only to AppData was the original invisible-widget bug),
2. runs `Rainmeter.exe "!RefreshApp"`, waits 2 s,
3. runs `Rainmeter.exe "!ActivateConfig" Bomboclat Bomboclat.ini`.

Drag the panel anywhere. (The .bat's “double-click toggles click-through”
line is stale — the current skin has no background meter; drag moves it,
right-click → Rainmeter menu controls it.)

### Regenerate the teddy art

```bash
pip install Pillow        # once, Windows Python
python widget/make_frames.py
```
Writes `widget/Bomboclat/frames/<mood>.png` (600×600 sheet) **and**
`<mood>0..3.png` (300×300 singles Rainmeter actually shows). Re-run the
installer .bat afterwards to copy them into Rainmeter.

## 5. Data contract (what I read, exactly)

All files live in `data/` and are served read-only at `/data/<name>` by
`web/server.py` (allowlist of 5 names only — anything else 404s).

| File | Written by | I use it for |
|---|---|---|
| `history.csv` | collector (every 5 s) | Last line → all numbers + mood; last 60 → sparkline; all → report |
| `state.json` | collector (every 5 s, atomic `mv`) | **Widget only** (one-line latest sample) |
| `prediction.json` | brain (every 30 s) | Worried mood + prediction box text |
| `security.json` | guard (on event) | Scared mood (`epoch` age < 60 s) + guard line |
| `alerts.log` | collector + guard | “Last 5 alerts” list |

CSV header (order matters — `parseCsv` keys rows by it):
`timestamp,iso,hostname,cpu_percent,load1,mem_percent,disk_percent,temp_c,net_down_kbps,net_up_kbps,zombies,ncpu,idle_seconds`

`state.json` fields: `epoch, iso, hostname, cpu_percent, load1, mem_percent,
disk_percent, temp_c, net_down_kbps, net_up_kbps, zombies, ncpu, idle_seconds`
(**load before mem** — the widget regex follows this order).

`prediction.json`: `mood_hint` (`calm`|`worried`), `reason`, `*_pred_30min`.
`security.json`: `epoch` (0 = no event yet), `iso`, `reason`.

## 6. The web page, explained (`web/app.js`)

**Boot:** `tick()` runs immediately, then `setInterval(tick, 2000)` — fetch,
decide, render, every 2 s. Each fetch uses `{cache:"no-store"}` or the
browser would serve stale JSON.

**`parseCsv`** (L42): split lines → header → object per row. `num(row,key)`
coerces to float with 0 fallback so one bad field can't crash the page.

**`decideMood(m, guardAgeSec, prediction)`** (L55) — the *only* mood logic,
checked top-down, first match wins:

```
scared    guardAge < 60 s
feverish  temp >= 75  OR  (temp < 0 [no sensor] AND cpu >= 90)
hungry    disk >= 85
haunted   zombies >= 5            ← bonus extra metric
tired     cpu >= 70  OR  load1 > ncpu
worried   prediction.mood_hint === "worried"
sleeping  idle_seconds >= SLEEP_AFTER_SEC (120)
happy     otherwise (default)
```

Thresholds must match `DESIGN.md` §B and `collector/collect.sh` — say that
out loud in the discussion; it's the “connected system” point.

**Render (`tick` L87):** fetch 4 files in `try/catch` (missing file = keep
going, page never white-screens) → last CSV row → numbers object → guard age
(`now − epoch`) → `autoMood = decideMood(...)` → demo override →
face/badge/sentence from `FACES[mood]` → beep **only on change**
(`mood !== currentMood`) → metric texts + bar widths → sneeze habit
(`net_down_kbps >= SNEEZE_KBPS=1000`) → time-of-day line → prediction text →
last 5 alerts (HTML-escaped `<`) → guard line → `drawSpark`.

**`FACES` (L14):** 8 moods, each = `{label, face (ASCII teddy), sentence}`.
Ears `(o)(o)`, muzzle `\_o_/`. **Demo buttons** (L152): clicking a mood
forces it for **30 s** (`manualUntil = now+30000`), renders instantly, beep;
Auto clears instantly; after 30 s it falls back to `autoMood`. *Explain why:
screenshots for every face without stressing the machine — but Auto (real
metrics) is always the default, the buttons never fake the data files.*

**Sound (L30):** WebAudio oscillator beep per mood (`BEEP` freq map),
created lazily on first click (browser autoplay policy), gain 0.05, 0.15 s.

**`drawSpark` (L66):** plain `<canvas>` 2D — last 60 samples, CPU green /
MEM orange, `y = h − (v/100)·h`. No chart library.

**`index.html`:** static skeleton with **ids** (`face`, `mood-badge`,
`m-cpu`, `b-cpu`, …) — JS does all filling. `<pre id="face">` preserves the
ASCII art spacing (`white-space: pre` in CSS).

**`style.css`:** one `.mood-*` class per mood recolours face+badge together
(`className = "face mood-" + mood`); metric cards, demo pill buttons,
gradient card, `@media (max-width:640px)` collapses to 2 columns.

**Report (`report.html`/`report.js`):** same parse, last 3600 s (fallback
last 720 rows), avg/max cards, canvas chart, table every 12th row
(12 × 5 s ≈ 1 min). Pure JS + canvas, no framework.

## 7. The server (`web/server.py`) — explain this too

- `ThreadingTCPServer` + `SimpleHTTPRequestHandler(directory=WEB_DIR)`:
  static page files for free; `PORT` env or 8080.
- `do_GET`: paths under `/data/` are intercepted — basename allowlist
  (5 files), served from `DATA_DIR` (env or `../data`) with `no-store`.
  Everything else falls through to static files. `log_message` silenced.
- **Why Python and not a framework:** stdlib only, zero install on a clean
  Ubuntu; the *monitoring* logic stays in bash (brief!). One file, ~60 lines.
- Live-change candidates here: change `PORT`, or add a file to the allowlist.

## 8. The widget, explained (`widget/Bomboclat/Bomboclat.ini` v3.3)

Transparent (no background meter — bear sits on your wallpaper). `Update=250`
ms. Three JSON feeds, same rules as the web page:

1. **Data** — `MeasureState` parent fetches `state.json` (`UpdateRate=1`,
   else the default 600-tick gap ≈ 150 s delay). One regex, 7 **plain**
   capture groups (PCRE rejects `(?P<name>…)`), children `MeasureCPU…Idle`
   pick `StringIndex 1..7`. **Field order is load-before-mem.**
2. **Mood** — `MeasureMood` Calc mirrors `decideMood` numerically:
   scared needs guard age, so `MeasureGuardAge` counts seconds since the
   security `epoch` **value changed** (watcher + `OnChangeAction` reset) —
   no timestamp parsing. Worried is a **string**, so `MeasurePred`
   `IfMatch=^worried$` sets `#MoodOverride#=6` (Calc only does numbers;
   variables in formulas need `#Name#`, measures are bare names).
   `IfConditionMode=1` + 8 `IfCondition`s on `MeasureMood` show exactly one
   `MeterBear*` and set `MeterMood` text (**Happy/Tired/… typed emotion**).
3. **Animation** — `MeasureFrame` (0-3 every 250 ms) `OnChangeAction`
   `[!SetOption … ImageName "#ROOTCONFIGPATH#frames\<mood>[MeasureFrame].png"]`
   on all 7 non-sleeping bears; `MeasureFrameSlow` (divider 3) for Sleeping.
   All bear meters start `Hidden=1`; the mood measure unhides one.
   Rainmeter Image meters can't crop sheets or animate GIFs → individual
   frame PNGs are required (that's why `make_frames.py` emits singles).

Text meters use the illustro pattern `MeasureName=…` + `Text=CPU %1%`.

**Rainmeter gotchas that bit us (bug-story gold):**
- Skin must live under `SkinPath` (`Rainmeter.ini`) — AppData-only copy = invisible.
- `UpdateRate` default 600 → stale/empty-looking numbers.
- Named regex groups, `#10;` line breaks, `[#Measure]#` refs, meter
  `IfCondition`, `ImageCrop`, `%s` time format — all invalid; log says so.
- Debug: set `Logging=1` in `Rainmeter.ini`, read `Rainmeter.log`
  (`RegExp matching error (-1)` = regex didn't match).

## 9. The art (`widget/make_frames.py`)

Pillow drawing, no assets: `teddy()` draws ears/body/belly/arms/feet/head/
muzzle, then eyes+mouth **per mood**; `extras()` adds sweat drop (tired),
growing honey pot (hungry), side heat waves (feverish), `!`+sweat (scared),
`?`+thought bubbles (worried), rising `Z`s (sleeping), ghost wisps
(haunted). `make_sheet()` places 4 frames with per-mood `bob`/`shake`
motion; `main()` writes the 600×600 sheet + four 300×300 singles per mood.

## 10. Discussion prep — say these sentences

**Demo script (5 min):** `./run.sh` → open page → show Happy/Sleeping →
CPU stress tab (`for i in $(seq 1 $(nproc)); do yes >/dev/null & done`) →
Tired→Feverish→(kill) Happy → tamper `guard/watched-demo.txt` → Scared →
widget mirrors it all on the desktop.

**Live-change rehearsals (10 min tasks — all one place):**
| TA asks | Change |
|---|---|
| “Sleep after 60 s” | `SLEEP_AFTER_SEC = 60` (`app.js:9`) |
| “New mood” | add `FACES` entry + one `decideMood` line + `.mood-*` CSS (+ widget mirror) |
| “Alert on new metric” | add threshold line in `decideMood` / collector alert |
| “Different port” | `PORT=9090` env or line 14 of `server.py` |
| “Change poll rate” | `setInterval(tick, 2000)` (`app.js:176`) |

**Explain-a-line targets:** `decideMood` priority order · `parseCsv` header
keying · why `no-store` · why beep only on change · why allowlist in
`server.py` · `UpdateRate=1` · why plain regex groups · field order
load-before-mem · `#ROOTCONFIGPATH#` · `IfMatch` for Worried · guard-age
tracker · `manualUntil` 30 s fallback · `temp<0` feverish fallback.

**Cross-part questions (any member, any part):** collector writes CSV+state
every 5 s · brain trend `recent+(recent−older)×6` → `mood_hint` · guard
events → Scared <60 s · thresholds live in DESIGN.md §B and must match in
collector + `app.js` + widget formula.

## 11. Troubleshooting (my part)

| Symptom | Check |
|---|---|
| Page blank/dashes | `./run.sh status`; `curl localhost:8080/data/state.json`; `tail data/web.log` |
| Mood stuck | Is `data/history.csv` growing? (collector's part) — face follows last line |
| Widget invisible | Skin under `SkinPath` folder? Re-run `INSTALL-WINDOWS.bat`; Manage → Skins → Bomboclat on |
| Widget numbers empty | Server stopped? wrong field order? log: `Logging=1` → `Rainmeter.log` |
| Port busy | `PORT=9090 ./run.sh` won't be needed — web is started by `run.sh`; stop first: `./run.sh stop` |
| Frames stale | `python widget/make_frames.py` → re-run installer .bat |
