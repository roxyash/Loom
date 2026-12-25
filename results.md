# search: which switch makes search-typing cheap?

## First answer (search-typing, commit 279864ed, main thread, M instructions, mean of all 240 steps)
**calm,away: 9.924 to 8.751, 11.8 % less. unseen: 9.926, nothing gained.** Upper bound (still): 6.654, 33 % less.
By the rule set beforehand calm,away is worth building if its pictures are right (not compared yet), unseen is dropped.

`JOBS=4 count.sh now:search-typing now:search-typing:TRY=calm,away now:search-typing:TRY=unseen now:search-typing:TRY=still`, then `kinds.py`:

| run | mean 240 | against no switch | key 24 | wheel 40 | after the wheel 32 | others 144 | median | p99 | max |
|---|---|---|---|---|---|---|---|---|---|
| no switch | 9.924 | | 32.51 | 9.93 | 5.74 | 7.09 | 7.55 | 45.58 | 51.88 |
| calm,away | 8.751 | -11.82 % | 30.79 | 8.62 | 4.58 | 6.04 | 6.60 | 44.40 | 50.67 |
| unseen | 9.926 | +0.02 % | 32.51 | 9.93 | 5.74 | 7.09 | 7.56 | 45.60 | 51.89 |
| still | 6.654 | -32.95 % | 30.09 | 7.10 | 0.99 | 3.88 | 4.24 | 47.51 | 50.37 |

Kinds: key f % 10 = 0; wheel f % 60 in 41 to 49 and 51; after the wheel f % 60 in 52 to 59.
With still 29 of the 240 steps are not painted at all, in the other three runs every step is. Not run yet: no switch a second time, calm alone, away alone, all three, chat-fling-live, pictures.

## Step 1: build (done)
`prepare.sh origin/check-search-now now` on 279864ed, Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the docker image swift:6.2.3-noble (download.swift.org is blocked here), Rust 1.100.0. The scripts ran without a change. The build took 36 minutes. The mark has its symbol.

