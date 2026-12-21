# Key Decisions

- **8-column CSV contract:** Expanded from 4 columns to 8 (`timestamp,cpu_percent,ram_percent,disk_percent,load_1m,open_connections,temp_c,users`) so `brain`, `face`, and `guard-dog` share one standardized format.
- **WSL thermal fallback (`NA`):** Output `NA` for `temp_c` when no thermal sensor exists instead of crashing or emitting invalid data.
- **Ignore live logs:** Added `collector/metrics.csv` to `.gitignore` so continuous logging does not pollute Git history.

## Brain
- **Moving average instead of the last reading:** one reading can spike (we saw fake 100% CPU values), so averaging the last 10 minutes stops one bad reading from changing the prediction.
- **Least-squares trend instead of comparing first and last reading:** it uses every reading in the window, so noise in one reading barely moves the slope.
- **Predicting with a trend fits our data** because the things we stress-test change steadily over minutes (CPU under `yes`, disk filling with `fallocate`), so a straight line is a reasonable guess for the next 30 minutes.
- **Limitation:** on WSL the disk is ~1 TB and logged as a whole number, so a 1 GB test file does not move `disk_percent`. The brain cannot predict "hungry" from that test on WSL.
- **Bash + awk, no Docker:** the brain only needs to read a CSV and do arithmetic, so it runs directly in Ubuntu.
