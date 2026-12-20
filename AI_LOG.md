# AI Usage Log

## Senses Module (`senses` branch)
- **What AI helped with:** Setting up WSL/Ubuntu tools, structuring Git/GitHub PR workflows, drafting `collector/collect.sh` and `collector/run_collector.sh`, and upgrading the collector from 4 columns to the 8-column CSV contract.
- **Manual verification performed:** Ran `./collector/collect.sh` and `./collector/run_collector.sh` locally on WSL 2, verified the 8-column output and `NA` thermal fallback, confirmed `.gitignore` keeps `collector/metrics.csv` out of Git, and verified the mixed 4-column/8-column CSV header issue.
