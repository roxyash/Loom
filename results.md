# rows: results, newest first

## State 19:32 UTC, all seven points done
**check-rows-1 = 1fb5e2ea, one commit on main 540253de (19:16 UTC), one changed line and a test.** Complete LoomDesktop suite on it: 4036 tests, 3 skipped, 0 failures (logs/suite-newest-main.txt). On that main without the repair the new test fails 28 times.
The counts, the pictures of the benches, the trace and the pulse were made one hour earlier on main 6e5d415f with the same line (30089c56, not in a branch any more) and **not repeated on 540253de**. In between main moved Painter.swift from Devkit/desktop/Sources/LoomDesktop to Sources/LoomUI/Renderer; the paths below are the old ones. texts/rows.md is the text, not sent.
The fault is **the other way round than it was described**: the app's way (rows reused) draws tiles 18 to 20 right, the window that paints all rows draws them wrong. The commit repairs that. **It does not repair tiles 21 to 23, which are wrong in both ways, so also in the app's (section 1).**

## 3, 4. The repair and its test
- Painter.isOwnShown: an element that has a place but no look yet counts as shown if it is not hidden. Before, it counted as not shown and its old place was dropped. Asked only in the frame of an animated change, never in a plain scroll.
- One implementation: onAnimatedUpdate of LoomCore has one reader, LoomDesktop/Painter.swift, which is the same code on Linux, Windows and the portable window of the Mac. The layers of the Mac do not go through it (read).
- New test testTilesThatAWheelBringsInDuringAZoomLookLikePaintedOnes: 3 to 5 and 5 to 3 columns, wheel up and down, with and without a change back, every step (steps 7 to 27, with the change back 15 to 34). **Without the repair 29 failures** (logs/new-test-without-repair.txt, all of them 3 to 5 with the wheel down, the other directions never showed it), with it none. It takes 37 s here in debug, beside a release build.
- Classes complete, debug, 0 failures: RowReplayTests 37, TransitionTests 38, TransitionSideTests 27, AnimationTests 125, MatchedGeometryTests 23 (scripts/rows-test.sh).
- **Complete LoomDesktop suite: 3995 tests, 3 skipped, 0 failures of the code** (4 processes, scripts/rows-suite.sh, logs/suite-fix.txt). One test failed in that run because my copy of the bundle had no LoomDesktop program beside it, ZoneDataTests.testTheProgramUsesTheFilesUnlessTheUserNamesAFolder, on main's bundle in the same way. With the program beside it ZoneDataTests passes.

## 3. Counts and pictures, release, main 6e5d415f against 30089c56 (scripts/rows-check.sh, the library of both packages is the same file)
Main thread, million user instructions, mean of all 240 steps (callgrind, logs/count.txt, logs/frames-*.json):
| scene | main | repair | |
|---|---|---|---|
| media-grid-zoom | 13.160 | 13.146 | -0.11 % |
| media-grid-fling | 5.172 | 5.165 | -0.14 % |

Both are under the limit of +0.1 %. That is no gain: one run each, and the changed line does not run in a plain fling, so 0.14 % is about the noise of this count.
Pictures: **equal byte for byte in 240 of 240 steps in both scenes**, main against itself too (logs/pair.txt). So neither scene reaches the fault.

## Does the repair change a picture of the app's way (rows reused)?
Yes, in a narrow case. In the plain zoom of the probe none was found: survey has looked at the rows of the first frame ahead. While another view pulses (the same holds by the code for a press, a swipe, a tab in motion: isCalm in Painter.swift, not run) nothing is reused and no row is surveyed. First tile pulses from step 0, wheel, change from 3 to 5 columns in step 16, rows reused, scripts/rows-pulse.sh, logs/pulse.txt: main and the repair differ in every step looked at from 19 to 32, 140 to 2884 of 294400 pixels, and the repair is nearer to the 1000 high reference in all of them (step 28: 169472 to 166596). Most of the distance to the reference stays: tiles that no frame had built before the change (LazyGrid builds only what is near), and the tiles of the kind of 21 to 23.

## 1, 2. Newest main and the cause (trace, logs/trace-main.log.gz)
- Main 6e5d415f shows the difference in the same place, steps 9 to 16 (logs/truth-main.txt, scripts/rows-trace.sh).
- **Reference:** the same run in a window 1000 high, in which no tile is outside, cut to the top 320. In every step the pixels that differ are painted/tall = reused/tall + reused/painted exactly (step 9: 13012 = 8690 + 4322). So where the two ways differ, reused rows are equal to the reference.
- Tile 18 has the same frame of the flight in both ways (step 9: 73 points = 146 pixels wide). 93 is the final width of its content, inside a tile that still flies.
- Cause: a tile outside the window is given up by cull before its content is asked for its look, so the content has no renderObject. At an animated change Painter.follow leaves out every element without one (isOwnShown), its old place is lost and it stands at the end at once. With reused rows survey asks for the looks of the whole row ahead, so the place is known.
- **The app's way has the same fault, farther outside:** tiles 21 to 23 fly while their content is at its end already, steps 11 to 16, in both ways alike (logs/split-main.txt). In the reference no tile is split. So a comparison of the two ways can't see them.
- KEY all's reading (cull ends the motion, isAway keeps it) is not what happens: no row of these tiles is passed over by isAway during the flight.

## 5. Does the app reach it? Read, telegram-macos loom 3ffdef5a
**No grid of the app changes its columns with an animation.** Shared media: packages/PeerMediaUI/Sources/PeerMediaUI/Loom/peermedia.window.loom:4, mediaColumns(w) = clamp(floor(w / 92), 1, 7), only from the width of the window; the rows are a List of HStacks, peermedia.photos.loom:353. The same in stories.media.grid.loom:65 and stars.peer_gifts.loom:315. There is no zoom of the grid, no pinch, no animation at it. A change of the window's size starts no motion (Animations.begin, still).

## 6. Open issue or request
Two searches (open issues with grid, scroll, tiles; requests with LoomDesktop, rows, animation, offscreen): none about it. The titles of main since 5985f907 that name a row were read as well. Three API requests more were refused by the form of the query.
