# KEY pixels: the drawing threads in media-grid-zoom

The conditions of #1384 are "frame time and p99 at or below the native baseline", and frame time is the processor time of ALL threads. verify-clock 1a5484a5 (5 rounds, GTK 4.20, both on lavapipe / llvmpipe, two cores) has the zoom here:

| ms per step | Loom, check-wheel-10 | GTK 4.20 | ratio |
|---|---|---|---|
| all threads, mean | 46.98 | 39.31 | **1.21** (1.12 to 1.23) |
| all threads, p99 | 78.27 | 64.34 | **1.21** (0.99 to 1.24) |
| threads of the driver | 42.53 | 37.67 | 1.14 |
| all but the driver's | 4.45 | 1.64 | 2.77 |
| of that main thread | 1.56 | 0.82 | 1.92 |

So the driver's threads alone are more than the whole of GTK. No work on the main thread can close these two conditions: **the pixels have to become fewer or cheaper.** Known so far: boxes under photos that are not drawn (check-ready-boxes = 33071011) take 11.5 % off the drawing threads by instructions. By calculation that leaves about 1.1. We need at least 15 to 20 % more, with the same pictures byte for byte.

Rules: README.md of this folder. The gpui fork stays unchanged (pinned in Devkit/gpui/Cargo.toml, nothing is sent there): what we may change is what LoomDesktop and Devkit/gpui/src/desktop hand to it. Base: `check-mix-1` = cfdb4633 (zoom with boxes on main bed25979). Take scripts and setup from verify-clock and verify-boxes (tools/total.sh counts all threads), and GTK from verify-gtk only if you need it for point 2.

1. Where do the drawing threads spend their instructions in the zoom? For the 240 steps of check-mix-1, by kind of draw and pass: photos, plain boxes, round boxes, shadows, letters and symbols, paths, the background of the window and of the scroll view, clears, passes with several samples per pixel and their resolve, copies, present. Ways: callgrind on the drawing threads (llvmpipe's shaders are made at run time: LP_DEBUG and GALLIVM_DEBUG give names, or a perf map with cpu-clock), or leave one kind of draw out at a time in a throwaway build and count all threads (tools/total.sh): the difference is its price. The second way is surer. Beside each kind: pixels covered per step (sum of the areas, clipped) and how often a pixel of the window is painted.
   Push this table first, it decides everything else.
2. The same for GTK as far as it can be read or measured: how often is a pixel painted there, which filter for photos, round corners by which way, does it repaint the whole window? (Benchmarks/NativeBaseline/Gtk4 on origin/native-linux-final.)
3. Things to look for, none of them proven:
   - the background of the window, of the scroll view and of the grid lies under photos everywhere: is it filled completely in every step? With `hidden::around` a quad can be painted around what hides it, but many small quads cost as well.
   - does a path in the picture (symbol of a video, badge) make gpui open a pass over the whole window with several samples per pixel? Then one path costs more than all photos.
   - photos and boxes with a radius: the shader works out the corner for every pixel. A photo could be painted as its inside without a radius and its four corners with one, if the pictures stay equal.
   - opaque photos drawn with blending; photos larger than their place that are cut by the clip instead of by the quad.
   - tiles that leave during the zoom and lie under others completely.
   - does the damage help here or does every step repaint everything, and what does working it out cost?
4. The worker that scales the photos: about 2.9 ms per step here against 0.8 in the GTK program (all but driver minus main). Same photos, same sizes? Read Benchmarks (BenchPictures.swift) against Pictures.cpp: the same filter and the same number of scalings per step? If ours does more or does it in a slower way, say so with numbers. It is code of the bench, so change nothing silently: a proposal in results.md, with what each side does.
5. Bounds before code: one throwaway switch for each idea, all threads counted. An idea goes on at 2 % or more of all threads. Then clean commits on `check-pixels-N`, tests as in verify-boxes section 6 (scales 1 to 2, damage, atlas without room), 240 pictures in the zoom, the fling and the search, main thread at most 0.1 % dearer in all six scenes.

Results: verify-pixels. Push after every finished step. Never open a pull request, never write in an issue.
