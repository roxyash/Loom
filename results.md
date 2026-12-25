# change: the ten frames in which media-grid-zoom changes its columns, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0, valgrind 3.22.0.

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
