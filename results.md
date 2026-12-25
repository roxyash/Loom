# search: which switch makes search-typing cheap?

**State: A to F are done. check-search-1 (f5e11a70) is on main b4c0e82a: search-typing 13.2 % fewer main-thread instructions, chat-fling-live unchanged, same pictures, no new test failure. No pull request was opened.**
Not done: a comparison with Qt in this session, the second play of media-grid-zoom, counts of the media and sticker scenes on b4c0e82a (they were counted on 56fd92cd), the cause of the turned stack (D). Not proven: that media-grid-fling is not up to about 0.5 % dearer, the noise hides it (A). The time of all threads does not show the gain (B).

## F. check-search-1 on today's main b4c0e82a (f5e11a70)
Main went on by 100 commits during the work, 894f50af and be5ba68b among them rewrote the short ways of the painter. So the branch was made anew on b4c0e82a: the pose check is now in `isAtRest`, which both short ways ask. Two commits, code (4bdce13a) and tests (f5e11a70). No guard for matched geometry (see C).
- **LoomDesktop suite: 313 classes, 3874 tests, 2 classes with failures, none from the branch** (suite-later.txt). HeldCursorTests.testASelectionDraggedOffItsTextKeepsTheTextPointer fails 3 of 3 times alone, and 3 of 3 with the sources of main. ScenePhysicsTests failed once beside a running build and passes 3 of 3 alone on both sides (two-classes-alone.log).
- **Guards once more on this code** (guard-3.txt), failed assertions in RowReplayTests, TransitionTests, MatchedGeometryTests: pose 196, 106, 0; leaving in the short loop 15, 42, 2; leaving in the skipping of containers 26, 42, 2; host of a leaving view 2, 0, 0; offset 12, 0, 0; growth 10, 0, 0; growth times scale 5, 0, 0; the gain itself 1, 0, 0. Nothing taken out: 0. RestingPaintTests notices none of them.
- **Counts on this main** (`JOBS=4 count.sh latermain:... later:...`, same GPUI library on both sides): search-typing 9.817 to **8.524, -13.17 %** (key 32.31 to 30.22, wheel 9.68 to 8.28, after the wheel 5.65 to 4.46, others 7.03 to 5.88; p99 45.63 to 44.06). chat-fling-live 8.108 to 8.107.
- **Pictures**: search-typing 240 of 240. chat-fling-live 240 of 240, but only after a second look: the first comparison had 131 other pictures, all in the moving dust of hidden text. That dust runs on a clock that starts when the window gets the focus, and `hold` gives the focus at a moment that varies. Main against itself has the same 131 when the focus comes later. With `focus.sh` (the start of `hold` shifted by 0 to 14 s, or never) and `cross.py` (every run against every run): equal in 240 of 240 with the default start and moving dust, at 14 s, and without any focus. **pair.sh should fix that clock**, else chat-fling-live can show a difference that is none, on any branch.
- Before that the branch was on 7b555569 (e31b8079, kept as check-search-1-on-7b555569): 296 classes, 3669 tests, 0 failures. The state that A and B measured is check-search-0 (c180e10b, on 56fd92cd).

## A. check-search-1 (c180e10b) against main 56fd92cd
The second commit asks for a running transition once per frame instead of at every view. The GPUI library is the same file in both packages.
`JOBS=3 count.sh SIDE:search-typing SIDE:chat-fling-live SIDE:sticker-grid-fling SIDE:media-grid-zoom SIDE:media-grid-fling`, main and flag (= c180e10b), and `pair.sh SCENE - main main+ flag`

| scene | main | c180e10b | difference | pictures equal to main |
|---|---|---|---|---|
| search-typing | 9.939 (again 9.939) | 8.744 | **-12.02 %** | 240 of 240 |
| chat-fling-live | 8.265 | 8.265 | -0.00 % | 240 of 240 |
| sticker-grid-fling | 8.403 | 8.404 | +0.02 % | 240 of 240 |
| media-grid-zoom | 13.170 | 13.177 | +0.05 % | not asked |
| media-grid-fling | 5.358 | 5.390 | +0.6 %, see below | not asked |

search-typing by kind of step: key 32.54 to 30.76, wheel 9.81 to 8.49, after the wheel 5.77 to 4.60, others 7.13 to 6.07. p99 45.78 to 44.54, max 52.11 to 50.88. The 0.36 % more in chat-fling-live of the first commit is gone.
In the two media scenes photos arrive from another thread, so single steps are up to 1.9 M apart in both directions. media-grid-fling was played twice more on both sides (`count.sh main:media-grid-fling:P=2 ...`): main 5.358, 5.377, 5.342, check-search 5.390, 5.392, 5.351. Means 5.359 and 5.378, 0.35 % apart, while main alone spreads by 0.65 %. No regression can be told from the noise, and one of up to about 0.5 % cannot be ruled out. media-grid-zoom was played once.
The rebased e31b8079 (its own main was not counted): search-typing 8.737, chat-fling-live 8.266.

## E. Clusters kept when only the colours change: the bound (stopped here)
check-search-2 (b7ad1bcd) is a throwaway probe on check-search-1: every text that is cut into clusters goes through one of two functions, one for letters (text, font, kerning, without colour) that were cut before in this run, one for new letters. `KEEP=0,10,...,230 count.sh probe:search-typing`, then `letters.py`. Mean of the 24 key steps:

| | M per key step | texts per key step |
|---|---|---|
| new letters | 3.59 | 15.1 |
| letters cut before | **0.61** | 7.7 |

**0.61 M is under the limit of 1.5 M, so nothing is built.** It would be 2 % of a key step and 0.7 % of the mean at the very best. Most steps bring rows with texts that were not on the screen before. This corrects point 2 of step 6: the 4.05 M are real, but only a small part comes from highlights.
The first key step (0) counts the warm up as before, so a text from the warm up is "cut before" too.

## B. Time per step of search-typing, main against check-search (c180e10b)
`times.py search-typing 10 0-3 main flag main+`: 10 plays each in turns, the order turned around every round, pinned to all 4 cores, lavapipe, machine otherwise idle. ms per step, medians; ratios are the median of the 10 rounds with quartiles. The packages are built with LOOM_HOST_AVX2=0 and hold the throwaway mark and picture hooks, on both sides.

| | main | main again | check-search | main again / main | check-search / main |
|---|---|---|---|---|---|
| processor time of all threads (as tools/arena) | 13.98 | 13.68 | 13.86 | 0.985 (0.942 to 0.993) | 0.985 (0.954 to 1.026) |
| frame on the main thread (frameMs) | 1.95 | 1.92 | 1.66 | 0.978 (0.958 to 1.003) | **0.870 (0.842 to 0.892)** |

**The time of all threads does not show the gain**: main against itself is as far apart as main against the change. The main thread's frame is 13 % shorter, clearly outside the scatter. That is about 0.27 ms of 14 ms, so 2 % at most, and the software driver takes the rest.
How much of Loom / Qt = 1.11 is gone: not measurable here, about 0.02 of it by calculation (0.27 ms of 14 ms). Qt was not run in this session. The change alone does not bring search-typing to 1.00 in frame time.

## C. Every guard taken out, with the tests that are in the branch
On main 7b555569 with the branch on it. One guard at a time out of the code, then the classes RowReplayTests, TransitionTests, MatchedGeometryTests, PinnedHeaderTests, ChildSwapTests and OpeningRowsTests (`guard.sh`, output in guard-1.txt and guard-2.txt). Failed assertions per class; the classes not named passed. With nothing taken out all pass.

| guard | without it a test fails? | which |
|---|---|---|
| a view with a pose does not take the short way | yes | RowReplayTests 190, TransitionTests 106 |
| leaving(lastIn:) in the short loop over children | yes | RowReplayTests 15, TransitionTests 42, MatchedGeometryTests 2 |
| leaving(lastIn:) in the skipping of containers | yes | RowReplayTests 26, TransitionTests 42, MatchedGeometryTests 2 |
| a row that hosts a leaving view is drawn | yes | RowReplayTests 2 |
| a row with a view that has an offset is drawn | yes | RowReplayTests 12 |
| a row whose views grow by more than 16 points is drawn | yes | RowReplayTests 10 |
| the growth is multiplied by the scale of the parents | **no, now yes** | new test testAGrowingViewUnderAScaledParentReachesTheWindow, 5 |
| no short way in documents with matched geometry | **no** | no test noticed it, nor a new one written for it, so the guard is taken out |
| the whole gain (behaviour of main) | yes | RowReplayTests 1, containers are not skipped |

guard-1.txt also counts 12 failures of a throwaway test of the turned stack (D) and 1 of the scaled test, which had a wrong modifier then. They are not in the table.

## D. The fault under `.rotation(4)`
650c97ce is in 7b555569, and the difference is still there, also with the behaviour of main. **A person cannot see it**: at 260x300 it is 1 to 10 pixels of 78000, and the largest step of a channel is 1 of 255 (`turned.py`). Smallest document found: rows with a text on a plate in a turned stack; without text no picture differs. It is a test on branch check-turned-rows-0 (f931ab48). Nothing in it is worth sending before the launch. The cause was not looked for.

## Clean version against newest main (56fd92cd, both packages have the same GPUI library)
`JOBS=3 count.sh main:search-typing main:chat-fling-live main:search-typing:TRY=again` (main does not know TRY, so that is a second run), `JOBS=2 count.sh clean:search-typing clean:chat-fling-live`, `pair.sh SCENE - main main+ clean`

| search-typing | mean 240 | against main | key 24 | wheel 40 | after the wheel 32 | others 144 | median | p99 | max |
|---|---|---|---|---|---|---|---|---|---|
| main | 9.939 | | 32.54 | 9.81 | 5.77 | 7.13 | 7.59 | 45.78 | 52.11 |
| main again | 9.939 | 0.00 % | 32.53 | 9.82 | 5.77 | 7.14 | 7.59 | 45.81 | 52.10 |
| check-search-1, ce0ca7ca | 8.768 | **-11.78 %** | 30.81 | 8.50 | 4.62 | 6.09 | 6.63 | 44.59 | 50.89 |

chat-fling-live: main 8.265, ce0ca7ca 8.295, **0.36 % more**. That is above the noise: the new checks run for every view. A second commit is to take that away.
Pictures: search-typing 240 of 240 and chat-fling-live 240 of 240 equal to main byte for byte, main against itself too.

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

## Step 6: what a key step costs (done)
check-search-1, mean of all 24 key steps: 30.81 M. `KEEP=0,10,...,230 count.sh clean:search-typing` (reap.py of this branch keeps those parts), then `keys.py`. Inclusive costs. Indented rows are inside the row above and overlap each other where it says so. Whole list in keys-clean.txt.

| part | M per key step | share |
|---|---|---|
| layout with the update | 19.32 | 63 % |
| . text measured (Typesetter.measureText) | 11.51 | 37 % |
| . . clusters and places to break (LoomClusterText.breaker) | 4.05 | 13 % |
| . . glyph shaping (HostTextShaper.shape, part of it inside the row above) | 2.52 | 8 % |
| . . blocks made ready to draw (TextBlock.init, also called outside measuring) | 2.97 | 10 % |
| . runtime update (LoomRuntime.flush) | 5.40 | 18 % |
| . . the filter over 600 chats and 1600 messages (LoomSearch) | 1.57 | 5 % |
| . rest of the layout | about 2.4 | 8 % |
| painter | 6.49 | 21 % |
| . text (Painter.text) | 2.11 | 7 % |
| . rows surveyed for replay (Painter.survey) | 1.62 | 5 % |
| GPUI Window::draw | 2.21 | 7 % |
| GPUI renderer | 2.43 | 8 % |
| . damage | 1.32 | 4 % |

The three largest parts outside Typesetter itself:
1. **Painter without its text, 4.4 M**: rows that came or changed are surveyed (1.62) and get a new Look (Painter.look 1.29) before they are drawn.
2. **Clusters and break places in LoomCore, 4.05 M**: each new or newly highlighted text is cut into clusters again. The highlight changes only the colour and background of a part, the glyphs stay.
3. **Runtime update without the filter, 3.8 M**: props and locals of rows that stay (updateProps 2.69, updateRowLocals 2.52, they overlap).

Read only, not measured: that the clusters of point 2 can be kept over a highlight. #3278 (Typesetter) has no branch that plain git reaches here, so I could not see if it already covers part of point 2. "Nobody works on it" means only: not in the notes in prize/.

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

**Whole LoomDesktop suite on check-search-1 (ce0ca7ca): 294 classes, 3647 tests, 0 failures, 2 skipped.** `suite.sh OUT`, a debug build, every class in its own process under Xvfb with lavapipe, 5 minutes. That list was replaced by the one of F.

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

