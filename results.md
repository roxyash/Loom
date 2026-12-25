# KEY pixels: the drawing threads in media-grid-zoom, newest first

Base: check-mix-1 = cfdb4633 (zoom with boxes on main bed25979). Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image swift:6.2.3-noble, Rust 1.100.0, lavapipe of Mesa 25.2.8-0ubuntu0.24.04.5.

- 17:45 UTC: package of cfdb4633 built (Swift 1451 s and library 333 s side by side), it plays. Linked without the lld flags of package.sh, the same Swift program is in every package here. Rust library tests of cfdb4633: 872 passed, 0 failed, 13 ignored. Point 1 is being measured.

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
- Badges of videos are pictures made once by cairo, one texture each. Ours are a round box, a path and letters.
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

Proposal, not applied: read the mapped file in place and write into uninitialized memory. The pictures stay the same, 528 of 528 checksums. It is code of the bench and it uses unsafe buffers, so it is for the owner of the bench to decide. The number of scalings per step is the open half of this point, see below when it is counted in the program.

