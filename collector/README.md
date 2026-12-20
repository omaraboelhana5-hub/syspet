# Senses (`collector/`)

Collects system metrics from `/proc`, `/sys`, `top`, `free`, `df`, `ss`, and `who`, and outputs CSV.

## Scripts
- `collect.sh` — prints one snapshot to stdout.
- `run_collector.sh` — logs snapshots to `metrics.csv` every 5 seconds.

## Output Format (CSV)
`timestamp,cpu_percent,ram_percent,disk_percent,load_1m,open_connections,temp_c,users`

Example:
`2026-12-20T22:12:34,2.9,15.7,1,0.00,0,NA,1`

> Note: On WSL where hardware temperature sensors aren't exposed, `temp_c` safely outputs `NA` and `users` serves as the extra metric.
