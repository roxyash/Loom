# KEY table: the 12 conditions against GTK 4.20

Newest first. **State 20:12 UTC: all three scenes measured. Left: the split of the fling's main thread.** `all-on` = ce84d264 with the second thread, `allw-on` = the same with the photo worker of the bench replaced (scripts/worker.patch, code of the bench, columns of its own), `all-off` = ce84d264 without the thread, `main` = 5985f907.

**With the thread on `all` meets 10 of 12 and `allw` 11 of 12.** Not met by `all`: media-grid-zoom, time of all threads, mean by 4.51 ms per step (1.14) and p99 by 8.31 ms (1.14). Not met by `allw`: only the zoom's mean, by 3.74 ms per step (1.11, in 0 of 8 rounds).

## 1. The table
Each cell: median of the rounds, then the ratio to GTK as median of the ratios of one round (least to greatest), and in how many rounds the condition is met. Met = median at or below 1.00.
