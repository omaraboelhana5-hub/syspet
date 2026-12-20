# Bug Stories

## 1. Mixed 4-column and 8-column rows in `collector/metrics.csv`
- **What happened:** After upgrading `collect.sh` from 4 to 8 columns, `run_collector.sh` appended new 8-column rows under an old 4-column header already on disk.
- **Fix:** Deleted the old `collector/metrics.csv` and regenerated a fresh file with the 8-column header.

## 2. Intermittent `100.0` CPU spikes with `load_1m = 0.00`
- **What happened:** During idle 5-second sampling on WSL 2, `cpu_percent` occasionally printed `100.0` while `load_1m` stayed `0.00`.
- **Status:** Documented for awareness; worth refining the CPU sampling calculation in `collector/collect.sh` if it triggers false alerts in `brain`/`guard-dog`.
