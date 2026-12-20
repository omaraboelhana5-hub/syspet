# Senses (`collector/`)

Collects basic system metrics (CPU, RAM, open TCP/UDP sockets) and outputs CSV.

## Scripts
- `collect.sh` — prints one snapshot to stdout.
- `run_collector.sh` — logs snapshots to `metrics.csv` every 5 seconds.

## Output Format (CSV)
`timestamp,cpu_percent,ram_percent,open_connections`

Example:
`2026-12-20T01:52:35,2.1,16.1,0`
