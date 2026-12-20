# SysPet Design Document

## Senses Module (`collector/`)
- **Scripts:** `collector/collect.sh` (single sample) and `collector/run_collector.sh` (continuous 5-second logger).
- **Output file:** `collector/metrics.csv` (ignored by Git via `.gitignore`).
- **CSV Schema (8 columns):**
  `timestamp,cpu_percent,ram_percent,disk_percent,load_1m,open_connections,temp_c,users`
- **Environment note:** On WSL 2, no hardware thermal zone is exposed, so `temp_c` safely falls back to `NA`.
