# search2: the second round of search-typing

Newest first. base = check-search2-0 = c356686f: main 5985f907 with 4bdce13a and f5e11a70 picked onto it, no conflict.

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

building the packages of base and of the two switches, since 16:57 UTC (both libraries are built, the Swift parts are being compiled)
