# Decision log — options, choice, why (rewrite in your own words)

| Component | Options considered | Our choice | Why (in our words) |
|---|---|---|---|
| History format | CSV vs JSON Lines vs pipe-separated | CSV with header | awk and JS both read it without libraries; opens in a spreadsheet; header names the columns. See DESIGN.md A. |
| Brain method | Moving average vs trend (recent vs older) vs threshold-only | Trend: pred = recent + (recent − older) × 6 for 30 min | Threshold-only cannot warn *before* trouble (Worried mood). Our 5-min window matches how fast our stress tests ramp. TODO: confirm after stress diary. |
| Web serving | nginx static files vs a small Python server | nginx + JS polling the shared volume files | Fewest moving parts on a clean machine; browser polls `data/history.csv` every 2 s. Python would need its own code + failure modes. |
| Host metrics in Docker | container `/proc` vs mount host `/proc,/sys,/` ro | Host mounts ro (`/host/...`) | The pet must describe *your* computer, not its container (brief diagram). Read-only mounts + cap_drop ALL limit risk. |
| Guard visibility | own net/pid namespace vs `pid: host` + `network_mode: host` | host pid/net for guard only, non-root + read-only + no caps | A guard that cannot see host processes/ports protects nothing; node_exporter-style agents do the same. Trade-off noted for the discussion. |
| Temperature in VM | none vs CPU fallback | Feverish fallback: cpu ≥ 90% when temp = −1 | WSL/VM often has no sensor; the demo must still be able to show Feverish. Documented in DESIGN.md B. |
| Extra metric | zombies vs open files vs USB | Zombie count from `/proc/*/status` | Zero extra tools, classic OS topic, demonstrable in the diary. Bonus mood: Haunted. |
| Mood priority | per-part order vs one global priority | scared > feverish > hungry > haunted > tired > worried > sleeping > happy | One `decideMood()` in `web/app.js` = one place the TA live-change edits, and easy to explain line by line. |
