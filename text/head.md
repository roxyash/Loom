# KEY table: the 12 conditions against GTK 4.20

Newest first. **State 20:08 UTC: fling and zoom measured, the search runs now.** `all-on` = ce84d264 with the second thread, `allw-on` = the same with the photo worker of the bench replaced (scripts/worker.patch, code of the bench, columns of its own), `all-off` = ce84d264 without the thread, `main` = 5985f907.

## 1. The table
Each cell: median of the rounds, then the ratio to GTK as median of the ratios of one round (least to greatest), and in how many rounds the condition is met. Met = median at or below 1.00.
