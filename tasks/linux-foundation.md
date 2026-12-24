Read VERIFY.md on this branch and follow it: check a finished branch of this fork, don't change it. Push results to verify-KEY early and often.

KEY: linux-foundation
COMMIT: 1f33bb3b114e770d2857777bc014effe152cb216 (branch small-linux-foundation, two commits)
BASE: cfa17c85199391587ecb2c8be44e43499742ada1
WHAT: 1. Tile maps whose packed rows fit in 14 bytes and Tiled maps with number lists are drawn again in the optimized Linux package. 2. A replaced digit of contentTransition("textMorph") fades on Linux instead of jumping, and letters an interrupted morph had not shown yet stay hidden. The tile map faults show ONLY in the package of Devkit/desktop/package.sh.
FIRST: root, LoomTests classes RuntimeParserTests and every class with TextMorph, GID, Tile or Tiled in its name; Devkit/desktop, classes with Tile, Morph, ContentTransition, Game or Text in their name.
SUITES: root and Devkit/desktop, complete.
PICTURES from both packages, 480 x 320: a TileMap in which every row is the same tile; tilemap(tiled:) with CSV data and two layers; "Order \(n) of 20" with textMorph from 9 to 10 at 0, 0.05, 0.1, 0.2, 0.4 s, and "2 selected" to "3 selected".
EXTRA: media-grid-fling, how many of the 240 frames are drawn by BASE and COMMIT (131 of 240 expected before).
