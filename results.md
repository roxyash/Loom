# KEY boxes: a box right under an opaque photo is not drawn, newest first

Branch `check-boxes-0` = f0481c48 on main bed25979. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0.

## 8. For the text of a pull request

One sentence per commit:
- c19339f8: Whether a picture is opaque is asked of whole blocks of 1024 pixels, which costs 0.83 M instead of 5.5 M instructions for 1280 x 720.
- a03b77df: A box is not drawn when the next item is an opaque photo without radius that covers all of its device pixels under the same clip.
- f0481c48: A photo is searched for clear pixels only when it is shown a second time. (Can go: no gain in any scene, see section 4 for the one case it is good for. 48c5fc8f and the tests are written on top of it, without it they need a small change, that was not tried.)
- b18294d0: Test that the box comes back when the photo goes, moves or is replaced, with only the damaged area repainted.
- 48c5fc8f: A photo that finds no place in the atlas hides nothing. (Belongs into a03b77df.)
- bab29742: Tests for a photo that is cut and for a box thinner than a pixel.
- a88fc05d, only if calm is part of it: The walk over all photos after a frame does less for those that rest.

Before and after, main bed25979 and f0481c48, lavapipe, instructions, not times:

| | main | f0481c48 | |
|---|---|---|---|
| media-grid-zoom, main thread per step, mean | 12.676 M | 12.464 M | -1.7 % |
| media-grid-zoom, p99 | 39.86 M | 39.84 M | same |
| media-grid-zoom, all threads, whole run | 90.8 G | 81.5 G | -10.2 % |
| media-grid-fling, main thread per step, mean | 5.337 M | 5.214 M | -2.3 % |
| media-grid-fling, p99 | 10.28 M | 10.06 M | inside the noise |
| media-grid-fling, all threads, whole run | 41.1 G | 36.7 G | -10.6 % |
| chat-fling-live, sticker-grid-fling, search-typing, chat-stream-burst, mean | | | at most +0.06 % |

Pictures: equal byte for byte in all 240 steps of six scenes, and of the two media scenes with the processor renderer.

Tests that ran: Rust library tests on f0481c48 and on a88fc05d, the LoomDesktop suite on f0481c48 (no failure) and on a88fc05d (one failure that main has too, section 7a), 13 mutations.

Not checked: macOS, Windows, a real graphics card, wall time, peak memory, HostInputTests and LinuxPortalTests, the full test runs on bab29742 without the calm commit (only the tests of `stage::hidden` and the pictures ran on it), scenes at a fractional scale in the whole program (only in tests of the Rust library).

## First answer

- f0481c48 compiles without a fix. Rust library tests: 845 passed, 0 failed, 13 ignored. LoomDesktop suite: 3543 run, 2 skipped, 0 failed.
- media-grid-zoom, user instructions of the main thread, all 240 steps, `tools/count.sh main:media-grid-zoom boxes:media-grid-zoom`:

| | mean | median | p95 | p99 | max |
|---|---|---|---|---|---|
| main bed25979 | 12.675 | 12.017 | 19.87 | 39.87 | 46.54 |
| f0481c48 | 12.451 | 11.937 | 19.15 | 39.84 | 46.12 |

  M per step. 0.224 less in the mean (1.8 %), expected were 0.25. One run each here, repeats are in section 4.
- Pictures of media-grid-zoom, `tools/pair.sh media-grid-zoom - main main+ boxes`: main against main 240 of 240 equal, f0481c48 against main 240 of 240 equal, byte for byte.
- One defect found and fixed on check-boxes-1, see section 6.

## 3. Pictures

Steps of 240 whose picture is that of main bed25979, byte for byte (`scripts/pairs.sh`, it runs `tools/pair.sh SCENE - main main+ boxes fixed`; the processor renderer with `GPUI_RENDERER=cpu`):

| scene | main again | f0481c48 | bab29742 |
|---|---|---|---|
| media-grid-zoom | 240 | 240 | 240 (quiet round) |
| media-grid-fling | 240 | 240 | 240 |
| chat-fling-live | 240 | 240 | 240 |
| sticker-grid-fling | 240 | 240 | 240 |
| search-typing | 240 | 240 | 240 |
| chat-stream-burst | 240 | 240 | 240 |
| media-grid-zoom, processor renderer | 240 | 240 | 240 |
| media-grid-fling, processor renderer | 240 | 240 | 240 |

No step differs anywhere, so the shared atlas moved no photo in these scenes. The processor renderer was really in use: none of its 240 pictures of media-grid-zoom has the checksum of the wgpu one. wgpu here is the software driver lavapipe.

Later rounds of media-grid-zoom ran beside six callgrind processes, and there single steps (2, 26, 74, 98, 122) differ, main against main too: 238 and 236 of 240 equal; fixed 239, 239, 237, 236, 238; f0481c48 236. The raw pictures (steps 2, 26, 74, 98 were kept) differ in whole cells by up to 198 levels. Step 74 of main and main again was looked at: photos that are not decoded yet, the box in their place is visible. That is load, not the branch. A round on a quiet machine after that (logs/pair-quiet-zoom.log): main again, bab29742 and f0481c48 all 240 of 240 equal.

## 4. Counts of the main thread

M user instructions per step, all 240 steps, `scripts/counts.sh` (`tools/count.sh PKG:SCENE`), raw numbers in raw/.

media-grid-zoom

| | mean | to main | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| main | 12.675 | +0.00 % | 12.017 | 19.87 | 39.87 | 46.54 |
| main again | 12.703 | +0.22 % | 12.282 | 19.57 | 39.86 | 46.54 |
| a03b77df | 12.471 | -1.61 % | 12.142 | 19.27 | 39.81 | 46.08 |
| f0481c48 | 12.451 | -1.77 % | 11.937 | 19.15 | 39.84 | 46.12 |

media-grid-fling

| | mean | to main | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| main | 5.319 | +0.00 % | 4.418 | 9.04 | 10.07 | 14.18 |
| main again | 5.346 | +0.51 % | 4.428 | 9.05 | 10.58 | 14.18 |
| a03b77df | 5.222 | -1.82 % | 4.347 | 8.90 | 10.65 | 13.99 |
| f0481c48 | 5.196 | -2.31 % | 4.357 | 8.71 | 10.29 | 11.99 |

search-typing

| | mean | to main | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| main | 9.920 | +0.00 % | 7.547 | 30.06 | 45.59 | 51.86 |
| main again | 9.920 | +0.00 % | 7.542 | 30.03 | 45.59 | 51.85 |
| a03b77df | 9.921 | +0.02 % | 7.551 | 30.04 | 45.60 | 51.85 |
| f0481c48 | 9.924 | +0.04 % | 7.552 | 30.03 | 45.59 | 51.89 |

chat-stream-burst

| | mean | to main | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| main | 13.278 | +0.00 % | 9.903 | 23.87 | 24.76 | 128.83 |
| main again | 13.280 | +0.01 % | 9.903 | 23.86 | 24.76 | 128.79 |
| a03b77df | 13.282 | +0.03 % | 9.903 | 23.87 | 24.77 | 128.85 |
| f0481c48 | 13.280 | +0.02 % | 9.905 | 23.87 | 24.76 | 128.82 |

sticker-grid-fling

| | mean | to main | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| main | 8.375 | +0.00 % | 10.110 | 16.55 | 18.09 | 18.53 |
| main again | 8.377 | +0.02 % | 10.114 | 16.56 | 18.09 | 18.53 |
| a03b77df | 8.379 | +0.04 % | 10.122 | 16.56 | 18.10 | 18.54 |
| f0481c48 | 8.377 | +0.02 % | 10.112 | 16.55 | 18.08 | 18.54 |

chat-fling-live

| | mean | to main | median | p95 | p99 | max |
|---|---|---|---|---|---|---|
| main | 8.225 | +0.00 % | 7.475 | 15.62 | 29.31 | 136.63 |
| main again | 8.226 | +0.01 % | 7.463 | 15.60 | 29.30 | 136.68 |
| a03b77df | 8.228 | +0.05 % | 7.483 | 15.61 | 29.30 | 136.64 |
| f0481c48 | 8.229 | +0.06 % | 7.485 | 15.61 | 29.31 | 136.65 |

Repeats of the two media scenes, because two runs of main differ by up to 0.7 % in media-grid-fling (`scripts/quiet.sh`, table by `scripts/means.py`, p99 and max are means over the runs):

media-grid-zoom

| | runs | mean | means of the runs | to main | p99 | max |
|---|---|---|---|---|---|---|
| main | 4 | 12.676 | 12.648 to 12.703 | +0.00 % | 39.86 | 46.53 |
| a03b77df | 3 | 12.450 | 12.432 to 12.471 | -1.78 % | 39.84 | 46.10 |
| f0481c48 | 3 | 12.464 | 12.451 to 12.487 | -1.67 % | 39.84 | 46.14 |

media-grid-fling

| | runs | mean | means of the runs | to main | p99 | max |
|---|---|---|---|---|---|---|
| main | 4 | 5.337 | 5.319 to 5.358 | +0.00 % | 10.28 | 13.49 |
| a03b77df | 3 | 5.213 | 5.201 to 5.222 | -2.32 % | 10.50 | 13.99 |
| f0481c48 | 3 | 5.214 | 5.196 to 5.225 | -2.30 % | 10.06 | 13.64 |

The gain is the same in both commits: 0.21 to 0.23 M in media-grid-zoom, 0.12 M in media-grid-fling, and none in the other four scenes (at most +0.06 %). p99 stays. max of fling jumps between 11.4 and 14.5 from run to run, on main too.

Does f0481c48 bring anything over a03b77df? No: in the repeats it is 0.014 M dearer in zoom and equal in fling, no scene gains 0.3 %. By this measure it can go. What it is good for is in no scene: a page or a game that makes a new picture for every frame over a box. There a03b77df would search every new picture, 0.83 M for 1280 x 720 (c19339f8; 5.5 M with the search of main, `scripts/scan.rs`, both under callgrind), to save a box of about 0.003 M (0.22 M for 81 boxes).

## 5. All threads together

callgrind over the whole run from the first connection to the X server to the end, software driver draws, `JOBS=3 tools/total.sh main:SCENE main2:SCENE boxes:SCENE`, raw-total/. perf stat has no hardware counters on this machine (perf_event_open says ENOENT). M user instructions of the whole run, so start, 31 steps before and the steps after the 240 are in it; not per step.

| scene | | all threads | main thread | the four drawing threads |
|---|---|---|---|---|
| media-grid-zoom | main | 90831 | 4541 | 76431 |
| | main again | 90881 (+0.05 %) | 4542 | 76483 |
| | f0481c48 | 81543 (-10.2 %) | 4466 (-1.7 %) | 67659 (-11.5 %) |
| media-grid-fling | main | 41082 | 2584 | 31797 |
| | main again | 41078 (-0.01 %) | 2584 | 31797 |
| | f0481c48 | 36731 (-10.6 %) | 2543 (-1.6 %) | 27591 (-13.2 %) |

The four threads with nearly the same number each are taken for the drawing threads of lavapipe, by their size, not by a name. The gain is nearly all in them: the pixels of the boxes. A third fewer filled pixels, as expected in the task, was not measured as such. On a real graphics card this work is on the card, so this 10 % is only true for a machine that draws in software.

A first try (`RAST=1 tools/count.sh`, tags rast-*) counted the main thread only, because callgrind writes a part only for the thread that asks for it. Its column "all" says nothing and is not used.

## 7b. Counts of the calm commit

M per step of the main thread, `scripts/calm.sh` and `scripts/more.sh`.

media-grid-zoom

| | runs | mean | means of the runs | difference | p99 | max |
|---|---|---|---|---|---|---|
| without calm, bab29742 | 3 | 12.461 | 12.453 to 12.465 | +0.00 % | 39.83 | 46.13 |
| with calm, a88fc05d | 3 | 12.389 | 12.380 to 12.406 | -0.57 % | 39.82 | 46.04 |

media-grid-fling

| | runs | mean | means of the runs | difference | p99 | max |
|---|---|---|---|---|---|---|
| without calm, bab29742 | 3 | 5.221 | 5.210 to 5.235 | +0.00 % | 10.18 | 14.47 |
| with calm, a88fc05d | 3 | 5.159 | 5.144 to 5.178 | -1.18 % | 10.35 | 14.46 |

## 7a. With the calm commit, check-boxes-2 = a88fc05d (16080139 cherry-picked on check-boxes-1)

Cherry-picked without a conflict, compiles. Rust library tests: 860 listed, 847 passed, 0 failed, 13 ignored. This run also has all of check-boxes-1 in it.

Suite of LoomDesktop with the library of a88fc05d (so all of check-boxes-1 and the calm commit): 3543 run, 2 skipped, 1 failed: FieldSpellingTests.testMarksAreThoseOfTheWholeTextAfterAnyEdits. Alone twice: passed. It fails on main bed25979 too: `scripts/spell2.sh 85`, both libraries at the same time, three processes each on a loaded machine: main 3 of 52 runs failed, a88fc05d 0 of 54 (in another loaded round a88fc05d failed in 1 of 6). By reading: `FieldSpelling.check` stops after 4 ms of wall time and cuts its range there, so the result depends on the load. The branch has nothing to do with it, it is worth its own fix.

Pictures, wgpu, calm against main: media-grid-zoom 240 of 240, media-grid-fling 240 of 240.

## 6. Correctness, check-boxes-1 = bab29742 (check-boxes-0 plus three commits)

A defect was found and fixed (48c5fc8f): when the atlas has no room for a photo, `paint_image` returns an error and nothing is drawn. On main the box under it stays visible, on f0481c48 it was gone in every frame. Now a photo that failed counts as not opaque, so the box is back in the next painted frame. In the one frame where it fails for the first time the box is still missing; no redraw is asked for that. When this happens in life: the renderer can't allocate a texture (read in gpui, not seen in a run).

Read:
- The pixels of a `RenderImage` can't change and its id is given once, so a kept answer never becomes stale. A page or a game that changes makes a new picture with a new id for each frame. In the frame where a picture is seen for the first time the box is drawn.
- Upload into the atlas happens in the same frame, there is no photo that waits for its place. The only way to have none is the error above.
- wgpu and the processor renderer sample inside the texels of the photo's own tile, so nothing clear from a neighbour gets into its edge.
- The rounding is `snapped`, the same half toward zero rule as `snap_bounds` in gpui, on the same `settled` edges.
- `Enlarged` (processor renderer only) paints a photo in the same rounded place.

Tests, new in check-boxes-1:
- a box comes back when the photo over it goes, moves half away or is replaced by one with a clear part, and six pictures one after the other in the same place as a page or game would give. Scales 1, 1.1, 1.25, 1.5, 1.75, 2. One window of the processor renderer that repaints only the damaged area, against a window where the box is never left out: equal byte for byte in every frame. This is the test for damage.
- a box is drawn while the photo over it finds no place in the atlas.
- a photo cut narrower than the box, and a box thinner than a pixel.
Fractional scales were already in the tests of the branch.

Mutations, `scripts/mutate.py`, tests of `stage::hidden` plus `one_pixel_that_lets_light_through_makes_a_picture_not_opaque`: 13 guards taken out one at a time (same clip, photo outside its clip, opacity, radius, photo area, picture area, opaque, thin box, rounding, first sight, second sight, all blocks, failed photo). Each one fails at least one test. Photo area and thin box failed none before bab29742.

Not tested: damage in the wgpu renderer has no public entry for a test, there only the pictures of section 3 speak.

## 1. Compile

f0481c48 compiles, no fix was needed: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui, 2 min 47 s.

## 1c. LoomDesktop suite, complete, f0481c48

3543 tests run, 2 skipped, 0 failed: `scripts/suite.sh ~/r/tree-test/Devkit/desktop boxes0 2`, debug build of the Swift tests against the unmarked release library of f0481c48 (features capture), two processes side by side. Without PlatformServices, so HostInputTests and LinuxPortalTests are not part of it. Nothing failed, so nothing was repeated on main.

## 2. Packages

main bed25979, a03b77df, f0481c48 and bab29742 (check-boxes-1), Release, marked. The commits differ only in Devkit/gpui (the script checks it), so the Swift program was built once, from main, and each package has its own Rust library beside it (`scripts/libs.sh`, `scripts/so.sh`, `scripts/lib.sh`).

## 1b. Rust library tests, f0481c48

`cargo test --lib --features capture` binary, debug, all 858 listed tests spread over 4 processes with `scripts/shards.sh`: 845 passed, 0 failed, 13 ignored (marked so in the source). The three new tests of the branch are among them.
