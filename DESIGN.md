# SysPet Design Document

## Senses Module (`collector/`)
- **Scripts:** `collector/collect.sh` (single sample) and `collector/run_collector.sh` (continuous 5-second logger).
- **Output file:** `collector/metrics.csv` (ignored by Git via `.gitignore`).
- **CSV Schema (8 columns):**
  `timestamp,cpu_percent,ram_percent,disk_percent,load_1m,open_connections,temp_c,users`
- **Environment note:** On WSL 2, no hardware thermal zone is exposed, so `temp_c` safely falls back to `NA`.

## Brain Module (`brain/`) - owner: Youssef
- **Scripts:** `brain/predict.sh` (one prediction) and `brain/run_brain.sh` (repeats every 30 s).
- **Input:** `collector/metrics.csv` (uses `timestamp`, `cpu_percent`, `ram_percent`, `disk_percent`).
- **Output:** `brain/prediction.json` -> `{"mood":"worried|fine|learning","reason":"..."}` for the web page.
- **Method:** normal = average of all history; now = moving average of the last 120 readings (10 min);
  trend = least-squares slope; future = now + trend x 30 min. Future above the limit -> `worried`.
- **Limits (placeholder, to be set from stress diary):** CPU 70%, RAM 85%, disk 90%.
- **Minimum data:** 12 readings (1 minute) before predicting; until then the mood is `learning`.
