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
With still 29 of the 240 steps are not painted at all, in the other three runs every step is.

## Step 5: clean version `check-search-1` (on main 56fd92cd, no switches)
Main moved by 24 commits while this ran and wrote Transitions.swift anew, so the clean version is on 56fd92cd, not on 3df91682. What it changes: a running transition leaves the short way for plain views and containers on (calm), and a row out of sight is not drawn although a transition runs in it (away).

When the shortcut is wrong, and the guard for it. "Caught" = number of compared pictures that differ when the guard is taken out (`mut.sh`, throwaway build), against a painter with every shortcut off:

| case | what goes wrong | guard | caught |
|---|---|---|---|
| a view that moves by a transition takes the short way | its place, scale and opacity are lost | `transitions.pose(e) == nil`, and no short way during a transition in documents with matched geometry (read, not tested) | 84 + 30 + 15 + 34 + 33 |
| a view leaves as the last one in its parent | it is not drawn during its flight | `transitions.leaving(lastIn:)` is empty | 3 + 15 |
| a view in a row out of sight slides into the window | it is missing | no offset | 3 + 4 + 5 |
| a view leaves from a row out of sight and slides into the window | it is missing | the row is not a host of a leaving view | 2 |
| a view in a row out of sight grows into the window | it is missing | all growth of the row together is at most 16 points | 5 |

The throwaway switch `away` had none of the last three guards: its pictures were right in the two scenes, but it would have been wrong in these cases.
Compared and right: neighbours that slide (structuralAnimation), a transition in a scroll view that scrolls, a clipped parent with round corners, a blended, a faded and a scaled parent, a sticky header, a row that leaves during the flight. 6 new tests in RowReplayTests.

Not from this change: under a parent with `.rotation(4)` replayed rows are not byte for byte the painted ones in 5 of 12 compared steps. With the behaviour of main (switch m of the throwaway build) the same 5 steps differ, and with row replay off none does. That case is not in the tests.

**Whole LoomDesktop suite on check-search-1 (ce0ca7ca): 294 classes, 3647 tests, 0 failures, 2 skipped.** `suite.sh OUT`, a debug build, every class in its own process under Xvfb with lavapipe, 5 minutes. The list is in suite-clean.txt.

## Step 4: pictures on 279864ed (done)
`pair.sh search-typing - now now+ now:TRY=calm,away now:TRY=unseen,calm,away`, the same for chat-fling-live. Raw sums in shots/.

| scene | no switch again | calm,away | unseen,calm,away |
|---|---|---|---|
| search-typing | 240 of 240 | 240 of 240 | 240 of 240 |
| chat-fling-live | 240 of 240 | 240 of 240 | 240 of 240 |

Byte for byte against the first run without a switch. **Decision: 11.8 % with the same pictures, so calm,away is built cleanly. unseen is dropped.**

## Step 2 and 3: all counts on 279864ed (done)
`JOBS=4 count.sh now:search-typing:TRY= now:search-typing:TRY=calm now:search-typing:TRY=away now:search-typing:TRY=unseen,calm,away`, `JOBS=3 count.sh now:chat-fling-live now:chat-fling-live:TRY=calm,away now:chat-fling-live:TRY=unseen,calm,away`

| search-typing | mean 240 | against no switch | key 24 | wheel 40 | after the wheel 32 | others 144 |
|---|---|---|---|---|---|---|
| no switch, second run | 9.925 | +0.01 % | 32.52 | 9.93 | 5.74 | 7.09 |
| calm | 9.179 | -7.51 % | 31.04 | 9.15 | 5.12 | 6.44 |
| away | 9.283 | -6.46 % | 32.15 | 9.12 | 4.92 | 6.49 |
| unseen,calm,away | 8.754 | -11.79 % | 30.80 | 8.62 | 4.58 | 6.04 |

| chat-fling-live | mean 240 | against no switch | median | p99 | max |
|---|---|---|---|---|---|
| no switch | 8.258 | | 7.50 | 29.36 | 136.76 |
| calm,away | 8.258 | -0.00 % | 7.51 | 29.35 | 136.72 |
| unseen,calm,away | 8.256 | -0.03 % | 7.50 | 29.37 | 136.76 |

chat-fling-live neither gains nor loses. The noise between two runs of the same package is 0.01 %.

## Step 1: build (done)
`prepare.sh origin/check-search-now now` on 279864ed, Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the docker image swift:6.2.3-noble (download.swift.org is blocked here), Rust 1.100.0. The scripts ran without a change. The build took 36 minutes. The mark has its symbol.

