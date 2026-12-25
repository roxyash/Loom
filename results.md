# change: the ten frames in which media-grid-zoom changes its columns, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0, valgrind 3.22.0.

## 8. The result: check-change-4 d7c4f747 on check-wheel-26 7ffb3b47
Ideas 3 (repaired) and 1. Package `w26v`, packed only after its sources were compared with the commit (`release.sh`). Commands: `count.sh w26v:media-grid-zoom`, `raw.sh media-grid-zoom - w26v`, `steps.py main w26 w26v`. M of the main thread, change step / the step after:

| | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 | mean | p99 | max |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| main bed25979 | 24.5/10.3 | 39.9/18.6 | 46.5/20.9 | 24.5/12.6 | 16.6/9.0 | 31.9/16.9 | 37.3/20.1 | 19.2/12.6 | 30.8/9.6 | 46.4/17.6 | 12.72 | 39.86 | 46.54 |
| 7ffb3b47 | 24.3/4.8 | 38.0/7.8 | 44.4/6.0 | 24.0/4.2 | 17.0/2.8 | 31.6/7.9 | 35.6/6.8 | 19.4/5.7 | 30.9/2.1 | 44.9/4.2 | 3.90 | 37.99 | 44.93 |
| d7c4f747 | 20.0/9.4 | 31.0/14.4 | 40.9/6.0 | 22.1/4.3 | 14.9/3.3 | 27.6/10.7 | 33.7/6.8 | 17.5/5.7 | 30.3/2.1 | 38.7/9.7 | 3.81 | 33.70 | 40.95 |

- Pictures: 240 of 240 equal to main, byte for byte, 229 moved steps as on 7ffb3b47. No step after a change is above 14.4.
- Tests: SceneCarryTests, AnimationTests and OpeningRowsTests of d7c4f747 fail in the same 4 of 177 as 7ffb3b47 (logs/classes-13.log, classes-base26.log).
- In a list that slides at a change, only the rows that the slide can bring in are built at once (the way of the slide, of a running one too, and a quarter more), the others a frame later. The quarter is a guess for curves that swing over, no test drives a curve that swings further.
- 703b97b5 (idea 1) stays: with it 50 goes from 44.7 to 41.0 and 146 from 36.2 to 33.6, where idea 3 does nothing.
- 09533aa8 (idea 2) is NOT brought over: 2339e29f and 862eee4f do a part of the same there and it does not pick. On 3dedac93 it was worth 1.0 to 2.0 M in the change steps. Not counted on this base.
- For the aim of STATE 23:25 (the mean of the ten change frames): main 31.8, 7ffb3b47 31.0, d7c4f747 27.7, so 3.3 M less, 11 %. Nine of ten are 1.9 to 7.0 M cheaper, 194 only 0.6.
- Other scenes, `count.sh w26:SCENE w26v:SCENE`, mean of 240 in M, pictures of d7c4f747 against main:

| scene | 7ffb3b47 | d7c4f747 | pictures |
|---|---|---|---|
| media-grid-fling | 5.265, again 5.265 | 5.266, again 5.267 (+0.03 %) | 240 of 240 equal |
| search-typing | 9.918 | 9.924 (+0.06 %) | 240 of 240 equal |
| chat-fling-live | 8.217 | 8.220 (+0.04 %) | 240 of 240 equal |

- What 3dedac93 cost too much in media-grid-fling (section 5) is gone on 7ffb3b47.
- Did not run: the complete LoomDesktop and root suites (LoomCore is changed too, so both should), memory of d7c4f747, times on the clock, sticker-grid-fling and chat-stream-burst.
- The aim of 21 M is not reached. 33.7 is what these ideas give, section 5 says why the painting is the floor.

## 7. What a painted tile costs (STATE 22:15, point 4; a list, no code)
main bed25979, step 51: everything is painted, nothing changes. 20.92 M for 196 tiles, 107000 for one tile. Commands: `split.py keep-82`, `inside.py keep-82 . 60` (tables/inside-main-step-51.txt). Self cost, helpers given to their callers by share, so a few percent uncertain.

| what | calls in the step | per tile | M |
|---|---|---|---|
| walk of the elements, all | 840 elements | 4.3 elements, 47000 | 9.30 |
| - of it drawAfresh itself | 840 | 13800 | 2.70 |
| - the closure that draws the content, and paint | 702, 787 | 7800 | 1.52 |
| - draw, shaken, RowMoves.isEmpty | 840 each | 4900 | 0.96 |
| motions, value of each at this time | 738 | 3.8, 17700 | 3.46 |
| boxes, symbols | 702 | 3.6, 14700 | 2.89 |
| - of it Painter.box itself | 702 | 5400 | 1.06 |

What could be less:
1. 702 elements go through box, 206 rectangles come out (loom_quad). So about 500 elements a step, 2.5 for each tile, take the whole way and paint nothing: stacks that only hold others. By the self cost of box, the closure and paint (1512 + 1225 + 833) that is about 1.8 M, with their part of drawAfresh (3217) 3.4 M. The upper end only if such an element could be passed as cheaply as a frame-only one that has no motion (drawAfresh has that way for elements without a motion).
2. drawAfresh asks for swipe, tab, pin, tilt, press, card pose, cube and glass for every element, although the frame knows once that there are none (`isCalm` says it for most). Part of its 2.70 M, not split further.
3. RowMoves.isEmpty is asked 842 times, 0.25 M, the answer is one for the frame.
4. Animations.covers 1578 times and motion(of:) 738 times for 738 elements, 0.65 M: covers is asked twice for each.
5. The name of a photo is split into its parts by the bench for each of the 196 pictures (Collection.split, String), about 0.3 M. That is the bench, not the app.
Points 1 to 4 together are at most about 4.5 M of 20.92. So the painting of all tiles stays above 16 M with this way of working. Estimates from counts, nothing of it is built.

## 6. On the newest zoom, check-wheel-26 7ffb3b47: idea 3 repaired, check-change-4 ba29b7d5 (STATE 22:15)
check-change-3 as it was picked does NOT compile (meetRows has another form there). check-change-4 = check-change-3 + dea5e349 (nested views) + 140b104c (compiles) + 4c7e7581 (three wrong pictures, below) + tests.
Commands as in section 1 and 4: `count.sh PKG:media-grid-zoom`, `raw.sh media-grid-zoom - PKG`, `steps.py`. M, change step / the step after:

| | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 | mean | p99 | max |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| main | 24.5/10.3 | 39.9/18.6 | 46.5/20.9 | 24.5/12.6 | 16.6/9.0 | 31.9/16.9 | 37.3/20.1 | 19.2/12.6 | 30.8/9.6 | 46.4/17.6 | 12.72 | 39.86 | 46.54 |
| 7ffb3b47 | 24.3/4.8 | 38.0/7.8 | 44.4/6.0 | 24.0/4.2 | 17.0/2.8 | 31.6/7.9 | 35.6/6.8 | 19.4/5.7 | 30.9/2.1 | 44.9/4.2 | 3.90 | 37.99 | 44.93 |
| + idea 3, WITHOUT the third repair below, no commit | 20.0/9.7 | 31.5/15.0 | 44.7/6.0 | 24.3/4.2 | 16.6/11.6 | 25.6/25.9 | 36.2/6.8 | 19.8/5.7 | 27.2/15.8 | 36.7/30.2 | 4.10 | 36.20 | 44.69 |

- Pictures against main: 7ffb3b47 240 of 240 equal (229 moved), this row 240 of 240 equal (225 moved).
- Correction (20:20 UTC): this row was first labelled ba29b7d5. It was built from the sources before the third repair (the list that slides). With that repair the steps 122, 194 and 218 fall back to 30.7, 30.3 and 44.4 (ba29b7d5 plus idea 1), because the list slides there. A better form is being built.
- The third dearest step is now 146, where no row is new. Idea 3 can't help there and in 50.
- Not good yet: the steps 99, 123, 195 and 219 are painted in full with idea 3, on 7ffb3b47 they are moved. That is why 123 costs 25.9 and 219 30.2, and why the mean is 0.2 higher. The cause is being looked for.

### Wrong pictures that the 240 steps of the bench do not show, found by new tests, repaired
The tests play a grid twice, with the rows ahead one frame later and at once as before, and compare the picture after every step.
1. A scroll bar that shows stood wrong for one step (the limit of section 4): a cell that is not built counted with the height from the first number of columns. A planned row now counts with the height of the built ones, if all of these are equal. A grid with uneven cells keeps the old way.
2. A second change or a wheel in the very next step stayed wrong for the whole flight, the rows ahead were not there to fly. Every input and every change now builds them first.
3. When the list itself slides at a change, rows beyond the window show at once (4824 pixels wrong for one step). Then all rows are built in the frame of the change.

Tests: SceneCarryTests, AnimationTests, OpeningRowsTests, 177 tests each in its own process. ba29b7d5 fails in the same 4 as 7ffb3b47 itself, no other: OpeningRowsTests.testTheRestOfTheRowsFollowsInTheNextFrame, SceneCarryTests.testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack, .testATextOfAnotherSizeInAPressedTileIsShown, .testRowsThatAWheelBuildsDuringAZoomAreShownWhenALaterStepBringsThemIn (logs/classes-base26.log, classes-11.log). The five new ones pass. The complete suites did not run.

Known limits of idea 3:
- A second change in the very next step: views inside a clipped part of a new tile can fly on one side and not on the other, because which released row is used again is chance, on main too. Seen: one column of 4 pixels. The test for it uses tiles without an inner clip.
- A state change by a timer or an answer of the program (not by input, not through Screen.change) between the two frames does not build the rows first. Not tested.
- A view that reaches more than 64 points out of its row into the window shows one frame later. Lists that open have the same limit on main.

### Before that, on check-change-1
The repair: a grid beside or inside another view keeps the old way, else its kept scene was not taken up again (testAZoomBesideOtherViewsLooksLikeAPaintedOne). With it SceneCarryTests, AnimationTests and OpeningRowsTests on check-change-1 fail in the same 9 of 161 tests as 3dedac93 itself, each test alone in its process (logs/classes-*.log). One of the nine, OpeningRowsTests.testTheRestOfTheRowsFollowsInTheNextFrame, was not in the list of verify-whole: alone it fails 6 of 6 times on 3dedac93 too.

## 5. The other scenes, the tests, the floor (check-change-1 4abebb47 against 3dedac93)


Counts, `count.sh six:SCENE three:SCENE`, mean and p99 of 240 steps, M:

| scene | 3dedac93 | 4abebb47 | pictures against main |
|---|---|---|---|
| media-grid-fling | 6.649, again 6.839 / p99 12.52, 12.11 | 6.672, again 6.802 / 13.27, 12.30 | 240 of 240 equal |
| search-typing | 9.956 / 45.53 | 9.959 / 45.49 (+0.03 %) | 240 of 240 equal |
| chat-fling-live | 8.238 / 29.19 | 8.224 / 29.00 (-0.17 %) | 240 of 240 equal |

- media-grid-fling: two runs of the same code are 0.19 apart, so 0.2 % can't be decided there. The first pair is +0.35 %, the second -0.5 %.
- Seen beside it: 3dedac93 itself is much dearer than main in media-grid-fling, 6.65 and 6.84 against 5.24. Not looked for the cause.

### Floor
Of the 34 to 40 M that steps 50 and 146 still cost, by table (tables/split-ideas123.txt, step 50 / 146): layout and state 3.3 / 3.3, renderer, scene and bench 11.3 / 4.7, painting (walk, boxes, texts, looks, notes, photos asked) 16.3 / 14.7, motions 9.0 / 10.5.
- If starting the motions cost no more than reading them (3.5 M, main step 51), 146 would stand at 27 and 50 at 34.7. With the photos of step 50 still in the atlas at 27.5.
- So 21 M can't be reached while a change step paints every tile in the window: about 15 M painting, 3.3 M layout and state, 4.7 M or more for scene, renderer and bench are 23 M before any motion starts. The painting is the floor, that is what idea D (KEY keep) is about.
- What is left in the motions is flat, no function above 8 % of the step.

### Steps 61, 64, 182 and 186 of 3dedac93 (tables/split-steps-61-64-182-186.txt)
19.27, 16.07, 9.95 and 9.54 M. All painting: walk 8.40, 7.65, 3.74, 3.61, motions 2.91, 2.54, 2.72, 2.64, boxes 2.03, 1.91, 0.85, 0.83, layout 0.1 each, no state change. Step 61 has 2.06 in "frame, rest", the others 0.5 to 0.7.

## 4. Idea B: what works, one count per commit (check-change-1, base 3dedac93)
Commands: `count.sh PKG:media-grid-zoom`, `raw.sh media-grid-zoom - PKG`, `sums.py main.sums PKG.sums`. M user instructions of the main thread. Libraries and scripts as in section 1.

| step | main | wheel-6 | 1: 703b97b5 | 1+2: 09533aa8 | 1+2+3: head | step after: main | wheel-6 | head |
|---|---|---|---|---|---|---|---|---|
| 2 | 24.5 | 24.8 | 24.6 | 23.5 | 18.6 | 10.3 | 11.1 | 16.3 |
| 26 | 39.9 | 39.7 | 39.0 | 37.3 | 29.9 | 18.6 | 19.7 | 27.2 |
| 50 | 46.5 | 46.8 | 42.2 | 40.2 | 40.2 | 20.9 | 6.8 | 6.5 |
| 74 | 24.5 | 25.5 | 23.0 | 22.8 | 22.8 | 12.6 | 13.8 | 14.1 |
| 98 | 16.6 | 17.8 | 15.6 | 16.1 | 15.2 | 9.0 | 9.7 | 11.1 |
| 122 | 31.9 | 32.8 | 30.9 | 30.5 | 24.2 | 16.9 | 18.2 | 25.1 |
| 146 | 37.3 | 37.8 | 35.0 | 34.0 | 34.0 | 20.1 | 21.9 | 22.4 |
| 170 | 19.2 | 20.3 | 17.7 | 18.0 | 18.0 | 12.6 | 13.6 | 13.9 |
| 194 | 30.8 | 31.7 | 30.1 | 30.1 | 26.0 | 9.6 | 2.4 | 5.8 |
| 218 | 46.4 | 46.7 | 45.0 | 43.6 | 34.1 | 17.6 | 4.9 | 11.7 |
| p99 of 240 (third largest) | 39.86 | 39.67 | 39.05 | 37.30 | 33.99 | | | |
| max | 46.54 | 46.77 | 45.05 | 43.59 | 40.2 | | | |

Pictures: 1+2 and 1+2+3 each equal main in 240 of 240 steps, byte for byte. Commit 1 alone was not compared by itself.
The mean is not compared: it went between 6.9 and 9.2 for equal code, with the number of steps in which photos arrive (runs beside a compiler).

1. 703b97b5: an element whose style did not change but whose size did took the long way through a new model and 11 tracks. It now keeps its finished look.
2. 09533aa8: a new motion made 13 tracks. Now it has place and size, the other 11 are made when one is needed.
3. head of check-change-1: when a grid changes its columns, only the rows in the window are built in that frame, the ones ahead of it in the next one. The machine for that is there since lists open that way (hostRules.buildsRowsAheadLater). A moved frame builds them without a full painting, as long as the rows that stood keep their places.
   It moves work into the next step: 27 costs 27.2 (wheel-6 19.7), 123 costs 25.1 (18.2). Those two are painted steps in wheel-6 as well, because photos arrive.

Limits of 3, only read, not tested: the content height is an estimate until the rows ahead are built (seen: 84598 and 84238 points in step 218), so a scroll bar that shows could be off by a part of a pixel in the change step. It was not in these 240 pictures. Grids whose document has loadMore or handlers for appearing rows keep the old way.

### Tried and not taken
- Tiles that start outside the window get a motion without a look (check-change-2): pictures 240 of 240 equal, but only 0.6 M in step 26 and nothing in 218. The elements outside are mostly new rows, and those are what idea 3 moves.
- Photos that are not shown stay in the atlas, the newest 16 MB of them (scripts/unseen-pictures.diff, no branch): step 50 46.8 to 39.4, 146 37.8 to 36.2, 194 and 218 nothing, their photos are too many for the budget. Peak memory 353.2 MB against 335.8 without it (median of 5, `mem.sh media-grid-zoom 5 main two twoup`; main 328.2). And only 5 of 240 pictures stay byte for byte equal, because photos get other places in the atlas: in the steps looked at 176 to 1120 pixels differ, all by one level. So it breaks the rule for a change that only makes a step cheaper.

## 3. Idea C: the same change in the GTK program (only read)
GTK = origin/native-linux-final, Benchmarks/NativeBaseline/Gtk4/src. Loom = 3dedac93, Devkit/desktop/Sources/LoomDesktop.

| GTK | what it leaves out | what LoomDesktop does there |
|---|---|---|
| ZoomGrid.cpp:58-84 setColumns | A change writes `from` and `to` (three numbers each) into the tiles on screen. One start time and one share for all tiles, one radius for all (66-67). | One Motion object per element with 13 tracks (Animations.swift:746 init, :1147 shown), a model of 24 fields first (Painter.swift:1500). |
| ZoomGrid.cpp:44-45 | The start place is a sum from the index, for tiles that were not on screen as well. No old layout is kept. | LayoutSession hands over the old frame of every element that moved, Painter.follow puts each into a dictionary, `left` (:1072) takes it out. |
| ZoomGrid.cpp:103-122 populate | Tiles outside the window do not exist. Flying ones that leave are erased (107). | Rows are built half a window ahead and kept 1.5 windows, each has a view tree, a layout, a Look, and a motion when it moves (step 26: 274 passed over). |
| ZoomGrid.cpp:96-101 load | Which rows would be built ahead is an index range, no tile is made. | They are made in the change step. |
| ZoomGrid.cpp:126-154 draw | A tile is one object: photo or colour, badge, round clip. | Tile, Photo, Rect, Image, badge, symbol, text: up to 8 elements, each walked by drawAfresh (Painter.swift:915), most with an own motion. |
| ZoomGrid.cpp:139-143 | The colour is only drawn when there is no photo. | Both are drawn, as the scene says. |
| ZoomGrid.cpp:124, 144-150 | One texture per duration, made once. | Box, symbol and text per tile, the text of a new tile is laid out in the change step (2.62 M in step 26). |
| ZoomGrid.cpp:129 | Places on whole pixels, no size of the text or the padding is computed. | Layout with fractions of all elements. |
| Pictures.cpp:32-38, 40-49 | A texture stays as long as it is in the cache (by bytes), so going back to an old size uploads nothing. | The atlas gives up a picture that is not shown, coming back costs the upload again (6.19 M in step 50, 3.38 M in step 218). |

GTK does nothing in the change step that LoomDesktop does not do, it only has less of everything: no element tree, no layout, no style.

## 2. Idea A: the picture of a change step is NOT the picture of the step before
Command: `raw.sh media-grid-zoom ... main`, `near.py FOLDER main 1 25 ...`. The picture tool's label t is step t + 1, so the pair for step 26 is label 24 and 25. Raw: tables/near-main.txt.

| change step | pixels that differ from the step before, of 2448000 | by more than 8 levels |
|---|---|---|
| 2 | 2440146 (99.7 %) | 2437944 |
| 26 | 2406892 (98.3 %) | 2405399 |
| 50 | 1651865 (67.5 %) | 1315359 |
| 74 | 2078514 (84.9 %) | 1863811 |
| 98 | 2273337 (92.9 %) | 2273297 |
| 122 | 2418685 (98.8 %) | 2418457 |
| 146 | 1963130 (80.2 %) | 1579049 |
| 170 | 1745516 (71.3 %) | 1398591 |
| 194 | 1553146 (63.4 %) | 1084330 |
| 218 | 2302683 (94.1 %) | 2072828 |

Seen in the pictures of steps 2 and 26, three reasons:
- a tile that was not in the grid before stands at its final place at once, only known tiles start from their old place;
- every tile asks for its photo in the new size, and while that is not there the plain colour shows, so photos disappear in the change step;
- most changes come 24 steps after the last one, so the old flight still runs and the known tiles move in this step too.

So keeping the finished scene for one more step shows new tiles later than main does. Idea A as described is out.

## 1. Where the instructions of a change step go (3dedac93, counted before any code was written)
Commands: `count.sh six:media-grid-zoom main:media-grid-zoom`, `split.py keep-57 ...` (step f is part f + 31), phases by function name in scripts/phases.txt. Helpers (retain, memcpy, malloc, copies of structs) are given to their callers in proportion to the inclusive cost of the call, so a part is exact to a few percent, not to the digit. Million user instructions of the main thread. All ten steps and main: tables/split-1.txt.

| part | 26 | 50 | 146 | 218 | main, step 51 (all painted, no change) |
|---|---|---|---|---|---|
| state change, view tree of new tiles | 5.50 | 0.67 | 1.02 | 5.60 | 0.00 |
| layout | 3.49 | 2.64 | 2.30 | 3.91 | 0.10 |
| looks (style of an element for the painter) | 2.86 | 0.18 | 1.38 | 2.66 | 0.17 |
| motions: start, aim, value | 10.84 | 15.08 | 14.03 | 13.24 | 3.46 |
| photos asked for | 0.28 | 0.41 | 0.29 | 0.21 | 0.35 |
| walk of the elements | 8.89 | 11.84 | 9.79 | 10.30 | 9.30 |
| texts | 2.62 | 0.74 | 0.85 | 1.18 | 0.12 |
| boxes, symbols, scroll bar | 1.71 | 2.76 | 2.14 | 1.77 | 2.89 |
| notes for the kept scene | 0.43 | 0.44 | 0.27 | 0.44 | 0.01 |
| stage in Rust | 0.32 | 0.43 | 0.32 | 0.27 | 0.27 |
| scene built in GPUI | 0.57 | 1.23 | 0.85 | 0.71 | 1.23 |
| renderer: pixels of photos into the atlas | 0.01 | 6.19 | 0.10 | 3.38 | 0.03 |
| renderer: draw and present | 0.66 | 2.67 | 2.85 | 1.61 | 1.52 |
| bench and the rest | 1.49 | 1.47 | 1.63 | 1.46 | 1.46 |
| sum | 39.67 | 46.77 | 37.82 | 46.72 | 20.92 |

For elements outside the window (counted calls: elements with a motion / passed over because they are outside): step 26 533 / 274, 50 767 / 66, 146 610 / 86, 218 652 / 279. So by number of elements about 51 %, 9 %, 14 % and 43 % of the motions are for elements that this step does not draw. For the view tree, layout and looks the share is not known yet, it needs a log and follows.
- Largest part: the motions, about 20000 instructions for one element with a motion, 4500 in the step after.
- Painting everything without a change costs 20.92 already (main, step 51). So 21 M is out of reach for a step that paints all tiles and also changes them, as long as the painting itself does not get cheaper.

## 0b. 3dedac93 against main bed25979
| media-grid-zoom | mean of 240 | p99 (third largest) | max | moved |
|---|---|---|---|---|
| main | 12.72 | 39.86 | 46.54 | 0 |
| check-wheel-6 | 7.04 | 39.67 | 46.77 | 160 |

Pictures: `raw.sh media-grid-zoom ... main main+ six`: main again 240 of 240 equal, check-wheel-6 240 of 240 equal, byte for byte. The mean (8.08 in verify-whole) depends on how many steps the photos arrive in.

## 0. Build
- check-wheel-6 3dedac93 (package `six`) and main bed25979 (package `main`) build as Release packages without an error and without a fix, LOOM_HOST_AVX2=0, symbols kept.
- Correction of the first push: only `main` had the throwaway mark and picture tool. tools/mark.patch does not fit 3dedac93 with `git apply` (it does with `patch -p1`), so the first library of `six` was built without them and its first count is void. Rebuilt with both.
- `scripts/both.sh NAME` builds the Rust library and the Swift part side by side. Times: library 388 s, Swift 1596 s for `six`.
