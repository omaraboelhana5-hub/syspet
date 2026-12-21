# AI Usage Log

## Senses Module (`senses` branch)
- **What AI helped with:** Setting up WSL/Ubuntu tools, structuring Git/GitHub PR workflows, drafting `collector/collect.sh` and `collector/run_collector.sh`, and upgrading the collector from 4 columns to the 8-column CSV contract.
- **Manual verification performed:** Ran `./collector/collect.sh` and `./collector/run_collector.sh` locally on WSL 2, verified the 8-column output and `NA` thermal fallback, confirmed `.gitignore` keeps `collector/metrics.csv` out of Git, and verified the mixed 4-column/8-column CSV header issue.

## Brain Module (`brain` branch) - Youssef
- **What I asked AI (Claude):** to explain moving average and least-squares trend in simple terms, and to help write `predict.sh` step by step on our CSV format.
- **What I kept:** the 5-step structure (normal, now, trend, future, decide) and the awk code.
- **What I changed / decided:** removed the Dockerfile (I run the brain directly with bash), added `prediction.json` to `.gitignore`, chose the 12-reading minimum after the false "worried" bug.
- **How I verified:** ran it on calm data (fine), a CPU ramp (worried), and the 4-line sample (learning).
