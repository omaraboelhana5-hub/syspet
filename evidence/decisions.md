# Key Decisions

- **8-column CSV contract:** Expanded from 4 columns to 8 (`timestamp,cpu_percent,ram_percent,disk_percent,load_1m,open_connections,temp_c,users`) so `brain`, `face`, and `guard-dog` share one standardized format.
- **WSL thermal fallback (`NA`):** Output `NA` for `temp_c` when no thermal sensor exists instead of crashing or emitting invalid data.
- **Ignore live logs:** Added `collector/metrics.csv` to `.gitignore` so continuous logging does not pollute Git history.
