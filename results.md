# search2: the second round of search-typing

Newest first. base = check-search2-0 = c356686f: main 5985f907 with 4bdce13a and f5e11a70 picked onto it, no conflict.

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

