# Stress diary — every member does all 3 experiments on their OWN machine

For each experiment save: date/time, your commands, a screenshot of the pet
changing mood **with username and hostname visible** (keep a terminal showing
`whoami && hostname` next to the browser in the screenshot), and the matching
lines copied from `history.csv`. The brain is tested on this data.

Files: `evidence/stress-diary/<yourname>-cpu.png`, `<yourname>-disk.png`,
`<yourname>-memory.png`, and append the history excerpts under your name below.

## Experiment 1 — CPU: `yes > /dev/null &` for 2 min, then `kill %1`
| Member | Machine/hostname | Start–end | Pet mood seen | Screenshot | history.csv lines |
|---|---|---|---|---|---|
| TODO A | | | | | |
| TODO B | | | | | |
| TODO C | | | | | |

## Experiment 2 — Disk: `fallocate -l 1G big.tmp`, screenshot, then `rm big.tmp`
| Member | Disk % before → after | Pet mood seen | Screenshot | history.csv lines |
|---|---|---|---|---|
| TODO A | | | | |
| TODO B | | | | |
| TODO C | | | | |

## Experiment 3 — Memory: open many tabs/programs until MEM climbs
| Member | MEM % peak | Pet mood / alert seen | Screenshot | history.csv lines |
|---|---|---|---|---|
| TODO A | | | | |
| TODO B | | | | |
| TODO C | | | | |

After all three: revise the thresholds in DESIGN.md section B with the numbers
you actually observed (e.g. "idle CPU here was 8%, so tired starts at 70%"),
and note any surprising brain prediction (was it right?) in decisions.md.
