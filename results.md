# search2: the second round of search-typing

Newest first. base = check-search2-0 = c356686f: main 5985f907 with 4bdce13a and f5e11a70 picked onto it, no conflict.

## Where this session stopped (order of 17:50 UTC: the round ends)
Builds and tests that were running were stopped, nothing new was started.

**Hashes**: base = `check-search2-0` c356686f (main 5985f907 with the two commits of check-search-1). Switches = `check-search2-1` da80b609 (check-base-2 3486d6c4, the same two commits, then 14 throwaway commits). There is no clean version of anything.

**Proven**
- base has the count of the first round: 8.524 M, "ours" (without Window::draw and the renderer) 4.372 M. Split in section 1.
- 60 % of the text that a key step lays out is outside the window (section 2d).
- `ahead` (no rows ahead of the window) takes 0.81 M off the mean, all of it ours, and 10 M off the p99. The rows look the same in the steps looked at, the knob of the scroll bar does not.
- `carry` as counted (probe0): 180 of 240 steps moved, 240 of 240 pictures of search-typing equal to base, **-0.17 M against base, -0.25 M against the same package without the switch. Both are under the limit of 0.26 M.**
- Dropped: 2b (layout without a key, 0.07 M of the mean), 2c (damage is in the pinned fork), survey and Look of 2d (at most 0.16 and 0.13 M of the mean).

**Open, not proven**
- `carry` with the parts painted in one pass (841700c0): compiled (library without LTO) and right in the tests below, **never counted**. The extra memcpy it is meant to save was 0.43 M in each of the 144 others, so about 0.3 M of the mean by calculation, if all of it goes. Its pictures of search-typing were not compared either.
- Tests of da80b609 (debug): the new test with `pop`, `springGrow` and `grow` passes all 40 steps with at least 12 moved ones; `opacity` and `slide` passed on earlier commits and were not run again. Of the 146 tests of SceneCarryTests, RowReplayTests, TransitionTests and MatchedGeometryTests only the 11 in tt-carry.txt had finished, all passed. testAWheelBesideTransitionsLooksLikeAPaintedOne failed at step 33 on an early commit, very likely for the cause below, and was **not run again**. The LoomDesktop suite and `cargo test` were not run.
- `still` compiles, never run. `chat-fling-live`, `sticker-grid-fling` and the other scenes were not counted or compared with any switch.

**Four faults found on the way to `carry`, whoever builds it needs them**
1. A picture in place that is given up halfway must put the text scales of the frame before back (`stop_filling`).
2. A transition that ends during the flight: the view is at rest from then on, a view that leaves is gone (`Transitions.pose`, `hasLeft`).
3. A part of a transition outside its clip must not end the kept scene (`cull` in RowReplay.swift).
4. `loom_host_capture` marks painted frames as single ones but not moved ones, so letters that zoom had another size in tests only. The bench pictures were equal without this.

**Next step, if someone goes on**: count da80b609 with `TRY=carry` against base. If it is 0.26 M or more under base, write it cleanly on check-base-2 or its successor. Two smaller things to look at then: the 40 wheel steps open a kept scene that is never moved (+0.17 M each), the key steps pay 0.43 M for opening it. `ahead` needs a decision about the scroll bar first.
Hint for the owner of Typesetter.swift, read only: a new text is laid out about 1.5 times, once without a width, and a finished block is made each time (67 blocks for 35 layouts, TextBlock.init 2.99 M per key step), also for rows outside the window.

## 2. Bounds (first counts)
Package probe0 = check-search2-1 at ded3dc5c (its file `commit` says c9f900a3, the later commits were copied into the tree by hand while it was being built; check-base-2 3486d6c4, 4bdce13a and f5e11a70 picked onto it, and the switches; without a switch it does what check-base-2 with the search does). `KEEP=0,...,239 JOBS=3 count.sh probe0:search-typing probe0:search-typing:TRY=ahead probe0:search-typing:TRY=carry`. "ours" = without Window::draw and the renderer. M per step:

| run | what | mean 240 | against base | key 24 | wheel 40 | after 32 | others 144 | p99 | max |
|---|---|---|---|---|---|---|---|---|---|
| base | all | 8.524 | | 30.22 | 8.28 | 4.46 | 5.88 | 44.07 | 50.23 |
| base | ours | 4.372 | | 25.57 | 3.94 | 1.36 | 1.63 | 41.14 | 44.89 |
| no switch (check-base-2 below it) | all | 8.602 | +0.078 | 30.30 | 8.36 | 4.54 | 5.96 | 44.19 | 50.31 |
| no switch | ours | 4.451 | +0.079 | 25.65 | 4.02 | 1.44 | 1.71 | 41.26 | 44.97 |
| **ahead** | all | **7.713** | **-0.811** | 23.37 | 7.94 | 4.40 | 5.77 | 33.85 | 39.39 |
| ahead | ours | 3.565 | -0.807 | 18.74 | 3.60 | 1.31 | 1.53 | 29.21 | 35.50 |
| carry | all | 8.353 | -0.171 | 30.76 | 8.54 | 3.92 | 5.55 | 44.29 | 49.31 |
| carry | ours | 4.199 | -0.173 | 26.08 | 4.19 | 0.83 | 1.30 | 41.36 | 43.97 |

### 2d. Where the text of a key step is (`TRY=log`, debug build, `where.py texts.log`)
Mean of the 24 key steps. "new" = the text had to be laid out, "known" = its layout was kept.

| place of the text | calls | views | layouts | bytes of the new ones |
|---|---|---|---|---|
| in the window, new | 11.9 | 7.8 | 11.9 | 1080 (40 %) |
| **below it, new** | 11.1 | 7.7 | 11.1 | **1055 (39 %)** |
| **above it, new** | 5.5 | 3.5 | 5.5 | **528 (20 %)** |
| right of it (strip), new | 1.8 | 1.8 | 1.8 | 22 (1 %) |
| in the window, known | 25.5 | 19.2 | 0 | |
| below / above / right, known | 34.0 | 28.8 | 0 | |

**60 % of the text a key step lays out is not in the window.** A new text is also laid out about 1.5 times: once without a width, once with.

### `ahead`: no row ahead of the window (lazyMargin 0, rowPadding 0): -0.81 M, but the scroll bar
- Building these rows one frame later, as the zoom does, moves the work into the next step and gives the mean nothing. It lowers the mean only if the rows wait until no key follows any more, then the next key throws them away before they are built. In this scene the keys are 83 ms apart, so any wait above that reaches this bound.
- **Pictures: the rows are the same, the knob of the scroll bar is not.** The run is one step late as a whole (the shift KEY carry described). Aligned: 46 of 240 steps equal, in the other 194 (from step 41 on, while the bar shows) only the ends of the knob differ, 5 to 28 pixels in the steps looked at (55, 65, 75, 135, 175; in 0, 9 and 20 none), largest channel step 85. The height of the list is an estimate for rows that are not built, so the knob is a little longer or shorter.
- main builds all rows at once when the bar of an opening list shows (`finishOpening`), for that very reason. With the same rule here the pictures would stay equal, but the bar shows for 1.3 s after a wheel, so only the first five keys would gain: by calculation about 0.17 M, under the limit.
- **So it is not built. It needs a decision of the author: 0.81 M of the mean and 10 M of the p99 against a knob that is off by a pixel or two while someone types.**

### `carry`: the strip in the kept scene of the zoom: 180 of 240 steps moved, 240 of 240 pictures equal
- It fits into the one mechanism of the zoom: a view with a transition is painted in place (`SceneCarry.live(inPlace:)`, as a pressed tile that fades), everything else is taken over from the kept scene. Only wheel steps and key steps are painted.
- `pair.sh search-typing - base base+ probe0 probe0:TRY=ahead probe0:TRY=carry`: base+ 240, no switch 240, **carry 240 of 240**.
- The first count gains only 0.17 M, because `Carried::filled` split and joined the whole list of shapes once for each of the 18 parts in place: memcpy 0.83 instead of 0.40 M in the others. That is one pass now (841700c0), not counted.

## 1. The split of a step (base c356686f, done)
`KEEP=0,1,...,239 count.sh base:search-typing`, then `split.py TOOLS FOLDER KIND`. Whole lists, inclusive and self, with calls per step: split-other.txt, split-key.txt, split-wheel.txt, split-after.txt. base has a mean of **8.524 M**, the same as f5e11a70 on b4c0e82a (key 30.22, wheel 8.28, after 4.46, others 5.88), "ours" 4.372.

The 144 others, mean M per step (inclusive, indented parts are inside the row above):

| part | M | calls | what of it is for things that did not change |
|---|---|---|---|
| painter | 1.30 | | |
| . the strip's people in motion (drawMoving) | 0.54 | 16 | nothing, they change |
| . the rest of the walk | 0.76 | | all of it: 305 views are visited in total, 73 rows asked for, 25 of them replayed (0.09), the others are outside or in the strip. survey 0.06, startRows 0.06, replay 0.09, row 0.09, isAway 0.06, freeing old recordings 0.06 |
| Typesetter.sweep (is a text still used) | 0.16 | 1 | all |
| layout | 0.10 | 1 | all, settleVisibleRows is 0.04 of it |
| rest of the Swift frame and the stage | 0.06 | | |
| GPUI Window::draw | 2.12 | | |
| . texts (Block.paint_with) | 1.82 | 92 | see the next row |
| . . new glyphs drawn into the atlas (resolve_new_glyph) | 0.74 | 13 | nothing: the letters of the strip zoom with `.pop`, each step has a new size |
| . boxes and all else | 0.30 | | not split |
| renderer | 2.13 | | |
| . damage | 1.01 | | walks every primitive of the scene, pinned fork |
| . record, encode, submit and the rest | 1.12 | | only the damaged part is drawn |
| timers and wakes | 0.005 | | |

- **2b, layout in a step without a key: 0.10 M, or 0.07 M of the mean. Under the limit, dropped.**
- **2c: the walk over equal shapes is FrameDamage::advance, 1.0 M, in the pinned fork that stays unchanged.** It runs only when the software driver draws. Not ours to win.

A key step (24): layout 19.38, of it texts measured 11.53 (90.5 calls, 67.2 blocks made, 35.2 texts laid out), runtime 5.41, 11.9 rows built, layout passes 2.8. Boundaries laid out again before the root (`relayoutBoundaries`) 4.99, settling the rows 8.88. Painter 5.83, of it survey 1.56 and Look 1.22 (they overlap).

## 0b. The order of 22:15 UTC, first reading (no new count)
The same frames, once with everything and once without `Window::draw` and `WgpuRenderer::draw` ("ours", what is left on the main thread with the second thread). `kinds2.py`, M per step:

| run | what | mean 240 | key 24 | wheel 40 | after 32 | others 144 |
|---|---|---|---|---|---|---|
| main b4c0e82a | all | 9.817 | 32.31 | 9.68 | 5.65 | 7.03 |
| main b4c0e82a | ours | 5.665 | 27.66 | 5.34 | 2.55 | 2.78 |
| check-search-1 | all | 8.524 | 30.22 | 8.28 | 4.46 | 5.88 |
| check-search-1 | ours | 4.373 | 25.57 | 3.94 | 1.36 | 1.63 |

So the first round took 22.8 % of our own part, not 13.2 %.
From the key table of the first round, by calculation: a part of a key step counts a tenth in the mean. updateProps (2.69), survey (1.62) and Look (1.29) are at most 0.27, 0.16 and 0.13 M of the mean if they cost nothing at all, so survey and Look are out by the rule of 0.26 M and updateProps would have to vanish.
Switches in work: `TRY=ahead` (no rows ahead of the window, the most that building them later could bring), `TRY=log` (which texts a key step measures, and whether they are in the window), `TRY=carry`, `TRY=still`.
`TRY=carry` compiles. First tests (compare each step with a painted one, debug): with `opacity` 40 of 40 steps equal and at least 12 of them only moved, the zoom as before. Two faults found and being fixed: a picture in place that is given up halfway left the text scales changed, and a part of a transition outside its clip ended the kept scene.

## 0. First reading of the first round's frames (verify-search cg/later-search-typing, f5e11a70 on b4c0e82a), M per step
Not a new count: the marks that reap.py keeps, averaged by kind of step. The full split of point 1 follows when the package of base is there.

| part | others 144 | wheel 40 | after 32 | key 24 |
|---|---|---|---|---|
| all | 5.88 | 8.28 | 4.46 | 30.22 |
| stage_frame (all of the Swift side) | 1.61 | 3.54 | 1.34 | 25.47 |
| . painter | 1.30 | 1.44 | 1.00 | 5.83 |
| . layout | 0.10 | 1.74 | 0.11 | 19.39 |
| GPUI Window::draw (shapes to primitives) | 2.12 | 2.09 | 1.58 | 2.22 |
| WgpuRenderer::draw | 2.13 | 2.25 | 1.52 | 2.43 |
| . damage (FrameDamage::advance, in the pinned fork, only for software drivers) | 1.01 | 1.31 | 0.65 | 1.32 |

So in the others the painter is only 22 %, GPUI is 72 %. Two throwaway switches are written from that (branch check-search2-1, not compiled yet):
- `TRY=carry`: a view with a transition is painted in place in the kept scene of the zoom (`SceneCarry.live(inPlace:)`), so strip steps need no painter for the rest. One mechanism, on check-base-2.
- `TRY=still`: stretches of the scene that are the same as in the frame before are painted as cached GPUI views, with `stage::Steps`, which main has for spinners.

