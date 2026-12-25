# keep: the scene of the old flight kept through a change of the columns, results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr exported to /opt/swift/usr, only its swift, clang, lld and llvm programs in PATH), Rust 1.100.0.

## Where this session stopped (18:35 UTC, the round was closed by the owner)

**Branch: check-keep-21 = ac5d5adb on check-wheel-26 7ffb3b47** (a99d3930 the change, 6b3e848c the test, 2119498a and ac5d5adb the repairs). check-keep-20 = 25238bbc on 3c82bbc4 is the first form and has three faults, don't use it. Results: verify-keep.

Proven
- An element whose look stays is taken out of the scene of the old flight when a new flight starts, instead of being painted. Pictures of media-grid-zoom and of media-grid-fling: 240 of 240 byte for byte those of main bed25979.
- The ten change frames of the zoom: 31.02 and 31.18 M in the mean (two runs of check-wheel-26), 29.38 and 29.42 (two runs of earlier commits of the branch), 29.39 for ac5d5adb. That is 1.6 to 1.8 M off each, 5 to 6 %. Step 50: 44.4 to 38.7, 146: 35.6 to 32.3, 170: 19.4 to 17.3. Step 26 gains 1.0, 122 0.3, 194 0.1, step 2 nothing. p99 38.0 to 37.0, max 44.9 to 43.6.
- By the rule of STATE 23:25 that is about 0.07 M of the mean of 240 steps, 2 %. It could not be read off the mean itself, single runs differ by more than that.
- It covers both "LeavesNew" (the whole tile with its photo is taken over) and "BothNew" (box, badge, symbol and text are, the photo is painted). How the gain splits between the two was not counted. The largest gains are in the changes to fewer columns, where tiles fly out with their photo.
- scripts/glide.patch (an element taken over only aims its place and size) was never compiled, it belongs to the part of the other session.
- SceneCarryTests: no wrong picture, 42 of 45 pass, the other three fail on the base with the same numbers.

Open
- **"OutsideBoth" is not answered.** Read, not counted: such a tile starts the motion of the tile itself, of its photo box and, if it has one, of its badge, about 2.3 motions of 17 K, which is nearly all of the 40 to 47 K that it costs in table 1c (steps 2, 26, 218). It can't simply be left out: the next change comes while it still flies and must start from the place it has then. So it is the same work as making the start of a motion cheaper, or it needs a motion that is only written down and made when it is needed. The tool for the count is ready and compiles: scripts/probe2.py with table2.py (kinds by the place after the jump of the scroll anchor, tiles whose way crosses the window apart, motions apart for each kind). Its count was stopped.
- Not run on check-keep-21: the counts of media-grid-fling, search-typing and chat-fling-live against check-wheel-26, pictures of search-typing and chat-fling-live, `cargo test`, AnimationTests, the complete suites, an app window.
- What every painted frame pays for the notes (Look.seat, with a walk up for the colour of each text and image) was not counted, it has to be before this goes further.
- The upload to the atlas before the change (order 3 of STATE 21:50): only looked at. gpui's paint_image returns before it asks for the atlas tile if nothing of the picture is visible, and I found no other public call for it. verify-change section 4 shows that keeping photos in the atlas changes pixels.

Next step
1. `count.sh w26:SCENE k21:SCENE` for the three scenes. If one is dearer by more than 0.2 %, write the seat only while something flies.
2. Port ac5d5adb onto the branch of verify-change (check-change-4): both change the start of motions around `Painter.animated`, not the same lines as far as read.
3. Then the count with probe2.py for "OutsideBoth".

## 3. The same on check-wheel-26 7ffb3b47: check-keep-21 ac5d5adb, pictures equal in 240 of 240 steps (18:35 UTC)
Four commits on 7ffb3b47: the change of section 2, its test, and two repairs that the tests asked for. **Use this branch, not check-keep-20: that one has the three faults named below.**
Commands: `count.sh PKG:media-grid-zoom`, `raw.sh media-grid-zoom - k21 w26`, `sums.py main.sums k21.sums`, `ten.py`. M user instructions of the main thread.

| | mean of 240 | p99 | max | ten changes, mean | step after, mean | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| main-media-grid-zoom | 12.713 | 39.86 | 46.52 | 31.78 | 14.67 | 24.5 | 39.9 | 46.5 | 24.4 | 16.6 | 31.9 | 37.3 | 19.2 | 31.1 | 46.4 |
| w26-media-grid-zoom | 3.892 | 38.02 | 44.94 | 31.02 | 5.20 | 24.3 | 38.0 | 44.4 | 24.0 | 17.0 | 31.6 | 35.6 | 19.4 | 30.9 | 44.9 |
| w26-media-grid-zoom-AGAIN_1 | 4.095 | 38.00 | 45.18 | 31.18 | 6.49 | 24.3 | 38.0 | 44.4 | 24.2 | 18.1 | 31.6 | 35.6 | 19.6 | 30.9 | 45.2 |
| k21-media-grid-zoom | 3.850 | 37.02 | 43.59 | 29.39 | 5.86 | 24.4 | 37.0 | 38.7 | 22.6 | 16.0 | 31.3 | 32.3 | 17.3 | 30.8 | 43.6 |

- Pictures against main bed25979: check-keep-21 240 of 240 byte for byte equal, 229 moved, check-wheel-26 itself too.
- The ten change frames are cheaper in all nine changes after the first: compare the lines above. The mean of 240 and "step after" can't be compared between single runs: photos that arrive late make steps 75 to 79 painted ones in some runs, on both sides (count4.log to count7.log).
- media-grid-fling, `pair.sh media-grid-fling - main k21`: 240 of 240 byte for byte equal to main, no step moved there. Not counted.
- SceneCarryTests, every step, each test in its own process: **no picture differs**, 42 of 45 pass. The three that fail are testRowsThatAWheelBuildsDuringAZoomAreShownWhenALaterStepBringsThemIn (3 moved for 4), testATextOfAnotherSizeInAPressedTileIsShown (1 for 6) and testAPartOfAPressedTileThatLeftTheWindowDoesNotFlyOnWhenItComesBack (1 for 24), by the number of moved steps, with the same numbers on 7ffb3b47 itself.
- New test testAChangeDuringAZoomTakesWhatStaysOutOfTheKeptScene: 11 kinds of tiles, 3 zooms, with and without a wheel, 66 plays of 12 steps, every picture equal. It also counts the shapes that were taken over (`Painter.taken`), so it can't pass by painting everything where 4 or 16 are asked for. For five kinds it asks for none (a text that wraps, another fill, gradient, shadow, another opacity).

### Three faults that the bench did not show, all repaired in ac5d5adb
1. **A text that wraps differently in its new width** kept its old lines (testAZoomInterruptedAtAnyMoment, seeds 1 and 6). The Look is the same object, the lines are not. A text or a symbol is taken over only if its layout has the same size as when it was painted.
2. A part that was outside the window and never painted, or one that waits to be painted again, could have been taken over as empty. Found by reading, refused now. A text whose inherited colour changed is refused as well.
3. While a row is recorded for replay nothing may be taken over: the photo was missing in the recording and the kept scene was lost for the rest of the flight (two views, 5 moved steps for 13, no wrong picture).

## 2. The wider idea D works on 3c82bbc4: check-keep-20 25238bbc, pictures equal in 240 of 240 steps (17:35 UTC)
What it does: when a new flight starts while the scene of the old one is still kept, an element whose look did not change (its Look object is the same one, plain kinds only: stacks, Rect, Text, Image) is not painted. Its motion is started as always, and its own shapes are taken out of the old scene, from where they stood there to where the element is now. A picture element is taken over too if it keeps its photo, one that asks for a new size is painted as before. Everything else is painted. 1 new file in Rust (carry/again.rs), about 40 lines in Painter.swift.
Commands: `count.sh keep:media-grid-zoom`, `raw.sh media-grid-zoom 25,26,50,146,218 keep`, `sums.py main.sums keep.sums`, `ten.py`. M user instructions of the main thread.

| | mean of 240 | p99 | max | ten changes, mean | step after, mean | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| main-media-grid-zoom | 12.713 | 39.86 | 46.52 | 31.78 | 14.67 | 24.5 | 39.9 | 46.5 | 24.4 | 16.6 | 31.9 | 37.3 | 19.2 | 31.1 | 46.4 |
| fourteen-media-grid-zoom | 4.203 | 39.41 | 46.76 | 32.28 | 5.56 | 24.7 | 39.4 | 46.5 | 25.2 | 17.8 | 32.8 | 37.6 | 20.2 | 31.8 | 46.8 |
| keep-media-grid-zoom | 4.148 | 38.07 | 44.78 | 30.29 | 5.92 | 24.7 | 38.1 | 40.3 | 23.4 | 16.4 | 32.1 | 33.8 | 17.8 | 31.5 | 44.8 |

- Pictures against main bed25979: 240 of 240 byte for byte equal, 225 steps moved.
- The ten change frames: 32.28 to 30.29 in the mean, all of them but step 2 (nothing flew before it) are cheaper: 50 by 6.2, 146 by 3.8, 170 by 2.4, 218 by 2.0, 74 by 1.8, 98 by 1.4, 26 by 1.3, 122 by 0.7, 194 by 0.3. They are now below main in the mean. p99 39.41 to 38.07, max 46.76 to 44.78.
- "Step after" is not a loss of the change: in this run a photo arrived in step 75, so one step more was painted (15 for 14). One run each, not repeated.
- Limits, only read, not tested: a colour that a text takes over from an element above it is not part of the proof (its Look stays the same object); only this one scene was played; no test of its own yet.
- The first build of it crashed in step 25 (the photo store was asked while the stage was borrowed), repaired before the push.
- Not in it, because starting the motions belongs to the other session: scripts/glide.patch, an element taken over only aims its place and size. Never compiled, only a hint.
- Next: the same on check-wheel-26 7ffb3b47 as `check-keep-21`, then the tiles that are outside before and after.

## 1c. The change frames of 3c82bbc4 by kind of tile (17:20 UTC)
Command: `count.sh probe:media-grid-zoom` with scripts/probe.py on 3c82bbc4, then `table.py DIR STEP...`. Number of tiles and M instructions inclusive, everything of the painter that belongs to the tile. The probe itself costs 0.4 to 1.1 M and is in the total.

| part | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 |
|---|---|---|---|---|---|---|---|---|---|---|
| total | 25.50 | 41.06 | 47.83 | 26.21 | 18.85 | 34.39 | 38.71 | 20.93 | 33.00 | 48.63 |
| tick (state set) | 0.01 | 0.01 | 0.01 | 0.24 | 0.27 | 0.01 | 0.01 | 0.01 | 0.01 | 0.01 |
| layout, view tree | 9.31 | 12.08 | 4.80 | 6.67 | 4.48 | 9.36 | 5.60 | 4.15 | 8.86 | 11.41 |
|   followed update | 0.19 | 0.85 | 1.61 | 1.35 | 0.95 | 0.99 | 1.38 | 1.14 | 0.87 | 1.23 |
| painter | 14.51 | 27.54 | 32.59 | 17.79 | 12.93 | 22.79 | 28.23 | 14.19 | 16.80 | 29.90 |
|   shown, aim | 3.49 | 9.06 | 12.86 | 6.84 | 5.14 | 7.60 | 10.92 | 5.52 | 5.73 | 10.97 |
|   photo asked | 0.89 | 1.42 | 1.63 | 0.66 | 0.37 | 0.77 | 1.43 | 0.55 | 0.36 | 0.90 |
|   endsOutside | 0.15 | 0.73 | 1.40 | 0.68 | 0.36 | 0.57 | 1.20 | 0.56 | 0.36 | 0.91 |
|   carry notes | 0.27 | 0.32 | 0.23 | 0.24 | 0.21 | 0.33 | 0.23 | 0.19 | 0.24 | 0.34 |
|   probe itself | 0.45 | 0.87 | 0.83 | 0.49 | 0.50 | 0.80 | 0.67 | 0.43 | 0.67 | 1.08 |
| stage: Scene::paint | 1.09 | 0.56 | 8.63 | 0.40 | 0.15 | 0.44 | 2.71 | 1.43 | 5.91 | 4.73 |
|   atlas upload | 0.01 | 0.00 | 7.34 | 0.00 | 0.00 | 0.14 | 1.82 | 1.05 | 5.61 | 4.01 |
| renderer | 0.45 | 0.66 | 1.48 | 0.36 | 0.27 | 0.51 | 1.10 | 0.40 | 0.40 | 1.01 |
| tiles BothNew: number, cost | 76, 9.23 | 114, 18.46 | 80, 13.57 | 0, 0.00 | 16, 2.44 | 64, 8.05 | 32, 5.55 | 14, 2.47 | 6, 0.40 | 80, 11.20 |
| tiles BothKept: number, cost | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 24, 2.08 | 0, 0.00 |
| tiles LeavesKept: number, cost | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 |
| tiles LeavesNew: number, cost | 0, 0.00 | 0, 0.00 | 74, 13.35 | 0, 0.00 | 14, 1.07 | 12, 1.13 | 72, 12.58 | 42, 5.44 | 0, 0.00 | 0, 0.00 |
| tiles ComesNew: number, cost | 4, 0.33 | 40, 2.69 | 0, 0.00 | 36, 6.34 | 40, 5.25 | 56, 7.35 | 24, 4.50 | 16, 2.81 | 60, 8.10 | 74, 9.99 |
| tiles ComesKept: number, cost | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 | 0, 0.00 |
| tiles OutsideBoth: number, cost | 40, 1.62 | 70, 3.28 | 36, 3.75 | 72, 9.42 | 42, 2.95 | 60, 2.79 | 24, 2.89 | 24, 2.39 | 70, 3.31 | 112, 5.17 |

- "BothNew": inside before and after, its photo is asked for in another size. "LeavesNew": inside before, outside after, it KEEPS the photo that it shows (the name says only that the new size is another one). "ComesNew": outside before, inside after. "OutsideBoth": outside before and after.
- **From step 74 on "before" is not reliable**: the list is scrolled then, and the probe does not take the jump of the scroll anchor into account. The sums are right, the kinds are for 2, 26 and 50. A tile that was only just built counts as inside before in step 26 if its first place is inside.
- A tile that was there before costs 170 to 180 K. Its six elements in motion need 17 K each to start ("shown, aim", 767 calls in step 50): that alone is about 100 K, most of it for a look that does not change. A photo asked for costs 8 K.
- Tiles outside before and after: 1.6 to 5.2 M (step 74 not counted).

## 1b. How many tiles keep their photo in a change: what idea D can save at best (17:05 UTC)
Command: `kept.py DIR STEP...` on the profiles of the plain build of 3c82bbc4. First number: calls, second: M instructions, inclusive. `hosted` is a photo asked for, `keepPhoto` is a tile that flies out of the window and so keeps the photo of the old size.

| calls, M | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 |
|---|---|---|---|---|---|---|---|---|---|---|
| hosted | 98, 0.89 | 152, 1.43 | 196, 1.63 | 79, 0.67 | 43, 0.38 | 89, 0.77 | 144, 1.43 | 66, 0.54 | 44, 0.36 | 107, 0.90 |
| keepPhoto | 0, 0.00 | 0, 0.00 | 74, 0.02 | 42, 0.01 | 0, 0.00 | 1, 0.00 | 64, 0.01 | 26, 0.01 | 0, 0.00 | 1, 0.00 |
| endsOutside | 16, 0.15 | 80, 0.73 | 154, 1.40 | 68, 0.68 | 36, 0.36 | 57, 0.57 | 120, 1.20 | 56, 0.56 | 36, 0.36 | 91, 0.91 |
| shown | 182, 3.49 | 533, 9.06 | 767, 12.92 | 400, 6.90 | 320, 5.20 | 463, 7.66 | 610, 10.97 | 346, 5.57 | 356, 5.77 | 652, 11.01 |
| image_paint | 22, 0.03 | 38, 0.07 | 196, 0.31 | 53, 0.07 | 7, 0.01 | 13, 0.02 | 136, 0.19 | 54, 0.08 | 44, 0.06 | 107, 0.16 |

- **In a change to more columns no visible tile keeps its photo** (steps 2, 26, 98, 194: 0; 122 and 218: 1). In a change to fewer columns about half of them do: 74 of 196 in step 50, 42 of 79 in step 74, 64 of 144 in step 146, 26 of 66 in step 170.
- So idea D in its plain form (paint every tile whose photo changes) can take something out of 50, 74, 146 and 170 only. The three dearest steps are 50, 218 and 26. 218 and 26 stay as they are, so **p99 (step 26, 39.4) and the max do not move at all by it**.
- A wider form could: not the tile is painted again but only its picture element, the other parts of the tile (box, badge, symbol, text) are taken out of the old scene. That works for every tile that was there before, in all nine changes after the first. This is what is being tried now.

## 1a. The ten change frames of check-wheel-14 3c82bbc4 by part (16:55 UTC)
Commands: `KEEP=... count.sh fourteen:media-grid-zoom main:media-grid-zoom`, `count.sh probe:media-grid-zoom`, `table.py DIR STEP...`. Million user instructions of the main thread, callgrind. Every number is the inclusive cost of the functions named in table.py. The two indented blocks are parts of the line above them.

| media-grid-zoom | mean of 240 | p99 (third largest) | max | painted | moved |
|---|---|---|---|---|---|
| main bed25979 | 12.71 | 39.86 | 46.52 | 238 | 0 |
| check-wheel-14 3c82bbc4 | 4.20 | 39.41 | 46.76 | 14 | 224 |

| part | 2 | 26 | 50 | 74 | 98 | 122 | 146 | 170 | 194 | 218 |
|---|---|---|---|---|---|---|---|---|---|---|
| total | 24.66 | 39.47 | 46.51 | 25.36 | 17.79 | 32.85 | 37.64 | 20.26 | 32.28 | 46.99 |
| tick (state set) | 0.01 | 0.01 | 0.01 | 0.12 | 0.01 | 0.01 | 0.01 | 0.01 | 0.27 | 0.01 |
| layout, view tree | 9.32 | 12.11 | 4.83 | 6.67 | 4.48 | 9.32 | 5.63 | 4.15 | 8.88 | 11.58 |
|   followed update | 0.19 | 0.85 | 1.61 | 1.35 | 0.95 | 0.97 | 1.38 | 1.14 | 0.87 | 1.35 |
| painter | 13.66 | 25.92 | 31.24 | 17.03 | 12.14 | 21.41 | 27.14 | 13.51 | 15.66 | 28.14 |
|   shown, aim | 3.49 | 9.06 | 12.91 | 6.90 | 5.20 | 7.65 | 10.97 | 5.56 | 5.77 | 11.02 |
|   photo asked | 0.88 | 1.43 | 1.63 | 0.66 | 0.37 | 0.77 | 1.43 | 0.55 | 0.36 | 0.90 |
|   endsOutside | 0.15 | 0.73 | 1.40 | 0.68 | 0.36 | 0.57 | 1.20 | 0.56 | 0.36 | 0.91 |
|   carry notes | 0.27 | 0.32 | 0.23 | 0.24 | 0.21 | 0.33 | 0.23 | 0.19 | 0.24 | 0.33 |
| stage: Scene::paint | 1.09 | 0.56 | 8.63 | 0.40 | 0.15 | 0.44 | 2.70 | 1.43 | 5.93 | 4.73 |
|   atlas upload | 0.01 | 0.00 | 7.33 | 0.00 | 0.00 | 0.14 | 1.82 | 1.05 | 5.63 | 4.01 |
| renderer | 0.44 | 0.66 | 1.47 | 0.36 | 0.26 | 0.51 | 1.09 | 0.41 | 0.38 | 0.97 |

- The table comes from a build with a throwaway probe in it (scripts/probe.py), its totals are within 1 % of the plain build. The split by kind of tile did not work in this run (no tile was counted), it is being repeated. So nothing here says yet how much of the painting is for tiles whose photo stays.
- "atlas upload" are photos whose pixels are there and that the renderer's atlas sees for the first time. No way of painting saves that.
- "shown, aim" is the start of the motions with the look of each element in motion. check-wheel-21 has commits against it.

## 0. Both Release packages are built (16:36 UTC)
- check-wheel-14 3c82bbc4 and main bed25979, `scripts/prepare.sh COMMIT NAME`, side by side, 45 minutes. No fix needed. prepare.sh and mark.py are those of verify-carry, reap.py keeps the steps named in KEEP.
- No count and no picture yet.
- This is the second session of KEY change (started 15:48), KEY keep since STATE 18:55 of work-notes.
