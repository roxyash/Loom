# KEY pixels: the drawing threads in media-grid-zoom, newest first

Base: check-mix-1 = cfdb4633 (zoom with boxes on main bed25979). Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image swift:6.2.3-noble, Rust 1.100.0, lavapipe of Mesa 25.2.8-0ubuntu0.24.04.5.

## State

20:45 UTC: done. **Proposed: check-pixels-5 = 99778469**, 4.8 % less processor time of all threads in the zoom, pictures equal, but the main thread is dearer than allowed. Point 2 is read and worked out, not measured. No time limit cut anything off.

To decide: (1) take check-pixels-5 in spite of the main thread, (2) the photo worker of the bench (worker/bench.patch, point 4), which brings p99 below GTK, (3) whether the renderer LoomDesktop picks by itself without a graphics card counts for #1384.

## Result against GTK 4.20, media-grid-zoom, by the clock

12 rounds in turns, cores 2 and 3, nothing else running, lavapipe on both sides, frame meter and rounds.py of verify-clock: `OUT=data/final scripts/versus.sh 12 mix=mix pixels=c7 worker=mixfair pixels-worker=c7fair`, table by `scripts/ratio.py`. Ratio = median of the ratios of one round (quarters of the 12 ratios).

| ms per step | GTK 4.20 | check-mix-1 | check-pixels-5 | check-mix-1 with the proposed worker | both |
|---|---|---|---|---|---|
| all threads, mean | 33.45 | 38.68 | 36.88 | 37.90 | 35.83 |
| ratio to GTK | 1 | 1.158 (1.148 to 1.179) | **1.100** (1.081 to 1.113) | 1.108 (1.099 to 1.162) | **1.064** (1.030 to 1.105) |
| all threads, p99 | 56.23 | 65.04 | 64.32 | 54.18 | 51.98 |
| ratio to GTK | 1 | 1.167 (1.123 to 1.193) | 1.137 (1.104 to 1.171) | 0.960 (0.925 to 0.996) | **0.936** (0.884 to 0.950) |
| threads of the driver, ratio | 1 | 1.089 | 1.025 | 1.094 | 1.045 |
| main thread, mean, ratio | 1 | 1.984 | 2.087 | 1.941 | 2.140 |

- **The mean of all threads is still not met: 1.10, and 1.06 with the worker.** p99 is met only with the worker (cheaper than GTK in 12 of 12 rounds).
- check-pixels-5 alone against check-mix-1: all threads -4.8 % (cheaper in 11 of 12 rounds), p99 no safe difference (7 of 12), main thread about +4 % by the clock.
- The worker alone: all threads -3.4 % (10 of 12), p99 -17 % (12 of 12). The p99 of the zoom are the steps in which many photos are scaled at once. It is code of the bench (point 4), so it was only tried here (worker/bench.patch), nothing on a branch uses it.
- The goal of 15 to 20 % fewer drawing costs is **not reached** by the clock. What is left of the photos is one shader run for each pixel in a pipeline of gpui with blending and depth test, and nothing outside gpui changes that.

### Beside it: without GPUI_RENDERER

All numbers of #1384 so far force `GPUI_RENDERER=wgpu`, so that both sides use the same driver. Without a graphics card LoomDesktop does not do that by itself: gpui rejects a software Vulkan unless it is asked for (gpui_platform_linux, renderer.rs, `SoftwareAdapters::Reject`) and draws with its own processor renderer. The same program, cfdb4633, the same harness, 7 rounds, `ENVS=A=1 OUT=data/default scripts/versus.sh 7 default=mix`:

| ms per step | GTK 4.20 on llvmpipe | LoomDesktop as it starts by itself | ratio |
|---|---|---|---|
| all threads, mean | 35.82 | 12.49 | **0.35** (7 of 7 rounds) |
| all threads, p99 | 59.54 | 33.04 | **0.55** (7 of 7 rounds) |
| main thread, mean | 0.85 | 10.01 | 11.7 |

So for a machine without a graphics card both conditions on all threads are met in the zoom by what a user gets, but the drawing is on the main thread then. Whether this counts for the issue is for you to decide, the two sides do not use the same driver here.

## 6. check-pixels-5 = 99778469, what was checked

It stands on check-mix-1: 24c16a58 the patches, f5da392c none for the processor renderer, 99778469 one more test. check-pixels-1 to -4 are earlier tries and not needed for it.

Pictures, steps of 240 equal byte for byte to cfdb4633 (`tools/pair.sh SCENE - mix mix+ c7`, c7 = 24c16a58, the commit before the last one, which only leaves the processor renderer alone):

| scene | cfdb4633 again | 24c16a58 |
|---|---|---|
| media-grid-zoom | 240 | 240 |
| media-grid-fling | 240 | 240 |
| search-typing | 240 | 240 |
| chat-fling-live | 240 | 240 |
| sticker-grid-fling | 240 | 240 |
| chat-stream-burst | 240 | 240 |
| media-grid-zoom, processor renderer | 240 | 240 |
| media-grid-fling, processor renderer | 240 | 240 |

One earlier play of cfdb4633 in search-typing (logs/pairs-1.log) differed from the other plays of the same program in all 240 steps. Four plays after it were equal to each other. The cause was not found, the pictures of that play were not kept.

Clock, all threads (`scripts/clock.sh`): media-grid-fling 22.44 ms, again 22.30, 24c16a58 22.39, no difference (7 rounds). Zoom with the processor renderer: 12.06 and 12.13 ms, no difference (6 rounds), so the last commit switches the patches off there.

Main thread, M instructions per step, all 240 steps, f5da392c against two runs of cfdb4633 (`scripts/counts2.sh mix mix2 c8`, logs/counts-2.txt):

| scene | cfdb4633, two runs | f5da392c | difference | at most 0.1 % |
|---|---|---|---|---|
| media-grid-zoom, mean | 4.181, 4.113 | 4.781 | +15 % | **no** |
| media-grid-zoom, only the steps that move | 2.485, 2.479 | 2.870 | +0.39 M, +15.6 % | **no** |
| media-grid-zoom, p99 | 37.96, 37.98 | 37.99 | same | yes |
| media-grid-fling | 5.190, 5.190 | 5.283 | +1.8 % | **no** |
| sticker-grid-fling | 8.404, 8.403 | 8.415 | +0.13 % | just not |
| search-typing | 9.920, 9.919 | 9.921 | +0.02 % | yes |
| chat-fling-live | 8.214, 8.216 | 8.224 | +0.11 % | just not |
| chat-stream-burst | 13.288, 13.288 | 13.292 | +0.03 % | yes |

**So the limit for the main thread is not kept in the zoom and the fling.** A part of the +15 % in the mean is chance: 31 of the 240 steps were painted anew in that run, 25 and 23 in the others, because photos arrive at other moments. The row of the moved steps is free of that. By the clock the main thread of the zoom is 0.07 ms dearer (1.48 against 1.41), all threads together are 1.8 ms cheaper. The cost only exists with a software Vulkan driver: with a graphics card or the processor renderer nothing is worked out. In the fling there is a cost and no gain by the clock.

Rust library tests of f5da392c: 875 passed, 0 failed, 13 ignored (888 listed). On 99778469, which only changes a test, the 9 tests of `stage::hidden` ran again and passed.

Mutations of the patches (`scripts/mutate3.py`, mutate4.py): painting the patch larger than the covered part and leaving all patches out are found by the new test. Five others are not: box lets light through, has a radius, has a border, clip of the box, clip of the photo below. None of these can change a picture, because a patch always lies under an opaque photo and is painted inside its clip. They only matter in the one frame in which a photo finds no place in the atlas for the first time.

Not checked: the LoomDesktop suite in Swift, macOS, Windows, a real graphics card, peak memory apart from the table of versus.sh, pictures of f5da392c itself (the ones above are of 24c16a58).

## 5. Ideas: what the counter says and what the clock says

| idea | instructions, all threads | processor time, all threads | pictures of the zoom | |
|---|---|---|---|---|
| patches (7632c638, then check-pixels-5) | -6.3 % | **-4.5 %** (cheaper in 11 of 12 rounds), check-pixels-5 -4.8 % (11 of 12) | 240 of 240 equal | **goes on** |
| background on cells of 8 pixels (check-pixels-2, then -4) | **-17.6 %** | -0.2 % (7 of 12) | 240 of 240 equal | given up |
| both (check-pixels-3 = e6feb387) | -18.1 % | -5.2 % (12 of 12) | 240 of 240 equal (f135bbc5) | not worth the second part |
| photos cut in two (throwaway) | -10.5 % | -8.1 % (5 rounds, noisy) | **11 of 240 equal** | given up |

**The two measures disagree, and the condition is processor time.** The background is one fixed color: many instructions, but each block of 4 x 4 pixels is written once and nothing is read from a texture. Photos read a texture for each pixel. So callgrind over all threads (tools/total.sh) must not decide about pixels alone. An earlier version of this file gave the patches up because of it, that was wrong. The -11.5 % for the boxes of check-ready-boxes is such a count too, its time was not measured here.
Clock: data/patches, `OUT=data/patches scripts/versus.sh 12 mix=mix patches=c1 pixels=c6 both=c5`.

- *Background*: 86 % of the background lie under photos. It is painted as rectangles on cells of 8 pixels, about 80 a step, that leave out what opaque photos cover: 0.23 of the window instead of 1 (`scripts/holes.py`, worked out).
- *Patches*: the box under a photo is dropped by check-mix-1. Where the photo covers another photo that was painted before, the box is painted after all, but only there. gpui draws opaque boxes first and with depth, so the driver throws the covered pixels of the lower photo away before its shader runs. The photos themselves are handed over unchanged, so nothing about their pixels can change.
- *Cut photos*: the driver works out the place in the texture from other corners then, and the rounding differs. Step 10: 18 pixels by 1 level, step 40: 266 pixels by up to 136 levels. So a photo must not be cut.
- Photos that are hidden completely: 3.5 of 114 a step, too few to be worth a commit of their own.
- Looked at and not possible from outside gpui: opaque photos without blending, no depth test, no division by alpha (see point 1), photos cut by the clip instead of the quad (gpui cuts the quad already, `clip_to_mask` in shaders.wgsl).


## 1. The table: what each kind of draw costs in the zoom

One kind of draw left out at a time in a throwaway build (`price.patch`, `price.rs`), callgrind over all threads and the whole run (290 steps with warm-up and end), `tools/total.sh try2:media-grid-zoom:LOOM_LEAVE=KIND`, logs/total-1.txt. Main again differs by 0.05 % (verify-boxes). Pixels are those of point 1a. "Clock" = processor time of all threads, section 1b, plus or minus 2 to 4 %.

| kind | draws a step | windows a step | M instructions | share | clock |
|---|---|---|---|---|---|
| everything, cfdb4633 | | 1.98 | 81658 | 100 % | 100 % |
| photos | 113.8 | 0.955 | 49097 | 60.1 % | 60 % |
| background of the scroll view | 1 | 1.000 | 15607 | 19.1 % | 7 % |
| round boxes (badges of videos) | 20.3 | 0.006 | 5232 | 6.4 % | |
| letters and symbols | 22.1 | | 4480 | 5.5 % | |
| both together | 42 | | 6082 | 7.4 % | 2 % |
| boxes that are still painted (photo missing) | 1.8 | 0.021 | not counted alone | | |
| boxes under photos | 94.5 | 0 (would be 0.954) | 0, dropped by check-mix-1 | | |
| shadows, paths | 0 | 0 | 0 | | |
| nothing is drawn at all: clears, present, copies, program | | | 11805 | 14.5 % | 8 % |
| for comparison: the driver draws no pixel (LP_NO_RAST=1) | | | 11739 | 14.4 % | 19 % |

- There is one pass a step with one sample per pixel. gpui e66a0f5 has no pass with several samples: a path is cut into tiles and its cover is worked out in the shader (wgpu_renderer.rs, `sample_count: 1` everywhere). So no path costs a resolve. In this scene there is no path at all, the symbols come as letters or pictures.
- Read, not measured: gpui draws straight to the target without a kept copy when more than 87.5 % of the window change (kept_frame.rs, MOSTLY_CHANGED), which should be so while all tiles fly. Working out the damage is main thread work of gpui and was not counted apart.
- How often is a pixel painted: 14 % once, 74 % twice, 11 % three times, 0.8 % more often, in the mean 1.98 times. GTK: 1.02 windows of photos over one background, about the same. **The background lies under the photos completely, 86 % of its pixels are covered by later photos.** 12 % of the pixels of the photos are covered by later photos, nearly never a whole photo (3.5 of 114).
- 88 % of the photo pixels are stretched (the photo flies), 12 % are drawn texel for texel.
- Photos have no radius, and are drawn with blending and a depth test. Both are fixed in the gpui pipeline "poly_sprites", nothing outside can change them. The same for the division by the alpha of a premultiplied texel, `paint_image` always asks for it.
- Of the 6082 M of badges only about 1350 M are in the four drawing threads, by comparing the threads of the two runs. 4510 M are in the thread that prepares the draws, and there the list of functions is full of LLVM: most of it is the driver compiling the shaders for round boxes and letters once, at the start. That is not paid in the 240 steps, so the share of the badges in the steps is smaller than 7.4 %. That is why the two single numbers add up to more than the pair.
- The thread that scales the photos is in these numbers too: 7827 M, **9.6 % of everything**, see point 4.

## 1b. First prices, by the clock (to look at, the counted table follows)

Processor time of all threads per step, `scripts/clock.sh media-grid-zoom 3 ...`, three rounds in turns, one program at a time. The library was compiled beside the third round, so single values jump by up to 10 %. Middle of the three ratios (least to greatest):

```
try                                            40.27 ms    +0.0 %  (+0.0 to +0.0)
try:A=1                                        39.93 ms    -0.8 %  (-1.4 to -0.7)
try:LOOM_LEAVE=photo                           16.08 ms   -60.1 %  (-61.1 to -59.7)
try:LOOM_LEAVE=back                            37.27 ms    -7.4 %  (-8.2 to -2.4)
try:LOOM_LEAVE=round+path+text+shadow          39.35 ms    -2.3 %  (-6.0 to +5.4)
try:LOOM_LEAVE=photo+box+round+path+text+shadow+back    3.05 ms   -92.4 %  (-92.6 to -91.7)
try:LP_NO_RAST=1                                7.55 ms   -81.4 %  (-83.5 to -80.2)
try:LP_PERF=no_depth                           39.28 ms    -2.5 %  (-6.0 to -1.1)
try:LP_PERF=no_blend                           38.21 ms    -4.4 %  (-10.0 to -1.7)
try:LP_PERF=no_tex                             40.31 ms    +0.7 %  (-0.7 to +10.5)
try:LOOM_TRY=under                             40.72 ms    +1.4 %  (-4.1 to +1.9)
try:LOOM_TRY=trim                              39.63 ms    -0.8 %  (-1.6 to +2.6)
try:LOOM_TRY=back                              38.73 ms    -3.8 %  (-8.1 to -1.7)
try:LOOM_TRY=trim+back                         40.18 ms    -1.0 %  (-1.0 to +1.0)
```

LOOM_LEAVE leaves one kind of draw out, LOOM_TRY is an idea: trim = a photo is cut where one side of it is covered, back = the background only between the photos. The photos are 60 % of everything, the background 7 %, round boxes, paths and letters together 2 % or less. LP_PERF=no_tex changed nothing, so it is not taken as a price of the filter.

## 1a. Pixels of a painted step, media-grid-zoom, cfdb4633

260 painted steps (240 and the 20 after them), `LOOM_PRICE=FILE`, `scripts/areas.py`. A list of what LoomDesktop hands to gpui, not what the driver counted.

```
260 painted frames, window 1800 x 1360 = 2.448 M pixels
kind                draws  M pixels  windows  hidden by later opaque  draws wholly hidden
text                 22.1    54.025   22.069                  51.0 %                  0.0
back                  1.0     2.448    1.000                  85.8 %                  0.0
photo               113.8     2.337    0.955                  12.0 %                  3.5
box-dropped          94.5     2.336    0.954                 100.0 %                 94.5
box                   1.8     0.050    0.021                   7.8 %                  0.0
round                20.3     0.016    0.006                  23.7 %                  2.7
photo pixels: stretched 87.6 %, one to one 12.4 %
pixels of the window painted 0, 1, 2 ... 7+ times (letters not counted): 0.00 % 14.16 % 74.33 % 10.75 % 0.72 % 0.04 % 0.00 % 0.00 % mean 1.982
photo cover per frame, windows: min 0.00 median 0.97 max 1.21
```

## 2. How GTK 4.20 paints the zoom (read in the source of gtk4 4.20.1, gsk/gpu, and worked out, nothing measured)

- How often is a pixel painted: `scripts/gtkgrid.py` works out the places of all tiles from ZoomGrid.cpp and the scene. 258 of 260 steps are drawn, 87.1 tiles a step, photo pixels 1.021 windows a step. 13.6 % of the pixels lie under no tile, 71.7 % under one, 13.8 % under two, 0.9 % under three or more. A tile that is hidden by others is painted all the same (Gsk looks for an opaque node that covers a whole container or at least 10 % of the window, gskgpunodeprocessor.c:65-70, 3785, 4290; no tile is that large).
- Below them lies the background of the window as one color. It is the first node of the pass, it is painted without blending or used as the clear color. There is no box under a photo: ZoomGrid::draw makes a color node only while the photo is missing.
- Filter: linear without mipmaps (GSK_GPU_SAMPLER_DEFAULT), as ours.
- Round corners: a rounded clip node, so every pixel of the photo works out the distance to four ellipses (shaders/roundedrect.glsl, rounded_rect_distance) and the coverage of its rectangle by `fwidth` (gskgputexture.glsl). So its photo shader is longer than ours, which has no radius here: the zoom scene writes cornerRadius(8 or 2) on a tile, but our photos come without a radius.
- No depth buffer in its pass. Ours has one of 16 bits, that is cleared, written by the background and tested by every photo.
- Badges of videos are pictures made once by cairo, one texture each. Ours are a round box and letters.
- The whole window is painted in each drawn step: every tile moves.

## 4. The worker that scales the photos

Both sides use the same filter: bilinear, four texels, weights of 8 bits, from an original of 512 x 512 (BenchPictures.swift `resized`, Gtk4/src/Pictures.cpp `scaled`). 48 photos in 11 sizes: 528 of 528 pictures have the same checksum on both sides (worker/sum-*). Ours does it in a slower way:

| one scaling, instructions | 512 to 126 | to 178 | to 298 |
|---|---|---|---|
| ours, BenchPictures.swift | 6.26 M | 12.37 M | 34.60 M |
| GTK program, Pictures.cpp | 1.45 M | 2.90 M | 8.10 M |
| ratio | 4.3 | 4.3 | 4.3 |
| proposal, worker/proposal.swift | 1.68 M | 3.35 M | 9.35 M |

Counted with callgrind outside the program (45 scalings minus 5, divided by 40), `swiftc -O -wmo` and `g++ -O3`, the build folder of both is release.
What ours does more: it fills the target with zeros through a `flatMap` over an array for each pixel (45 to 54 % of the time in a separate program), copies the whole original of 1 MB out of the mapped file before each scaling (4 to 17 %), and checks bounds and overflow for every byte. The GTK program reads the mapped file and writes into a vector.

Proposal, not applied: read the mapped file in place and write into uninitialized memory. The pictures stay the same, 528 of 528 checksums. It is code of the bench and it uses unsafe buffers, so it is for the owner of the bench to decide. 
Number of scalings: 540 in the whole run of ours (calls of `resized` in the callgrind file). For the GTK program 534 from step 0 on are worked out by `scripts/gtkgrid.py`, sides 126, 148, 178, 223, 298, so 2.2 a step on both sides: the same photos in the same sizes. The difference is only how one scaling is done. In our whole run this thread takes 7827 M instructions, 9.6 % of all threads. At 4.3 times less that would be about 1800 M, so about 7 % of everything.

