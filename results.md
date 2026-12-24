# linux-foundation

COMMIT 1f33bb3b114e770d2857777bc014effe152cb216, BASE cfa17c85199391587ecb2c8be44e43499742ada1. Ubuntu 24.04, Swift 6.2.3 (swift:6.2.3-noble), Rust 1.100.0, 4 cores.

While this ran, small-linux-foundation pointed to 56505d1. It differs from COMMIT in one added test case line in TextMorphStepsTests (60 letters and a digit). COMMIT is what is checked here.

## 1. Compile

- Root package with all tests, debug, COMMIT: builds, 588 s next to the Rust build.

## 2. FIRST

- Root, COMMIT: 28 run, 0 skipped, 0 failed. RuntimeParserTests 9, TextMorphStepsTests 10, TiledCompressionTests 1, TiledEllipseCollisionTests 5, TiledObjectTests 3. No class in LoomTests has GID in its name.
- Devkit/desktop, COMMIT: 92 run, 0 skipped, 0 failed. ContentTransitionTests 16, ElementTextTests 10, GameTests 8, NaturalTextAlignmentTests 3, SecretTextTests 6, TextAlongPathTests 6, TextMorphTests 7, TextQueriesTests 19, TextRollTests 10, TextSelectionTests 7. No class there has Tile in its name.
- Devkit/desktop with all tests, debug, COMMIT: builds, 326 s.
- Rust host library (Devkit/gpui, release, thin LTO, feature capture, no PipeWire): builds with warnings only.

## 3. SUITES

- Root, COMMIT, complete: 7177 run, 2 skipped, 0 failed (LoomTests 3328, LoomUIPortableTests 2868, the other 11 test targets 981). Run as separate `swift test --filter` calls, because all names in one call pass the argument limit.
- Devkit/desktop, COMMIT, complete: 2006 run, 0 skipped, 1 failed. The failure is ScenePhysicsTests.testAppearanceCommandsAndFixedTicksStayWithTheRightScene (ScenePhysicsTests.swift:104 and 105): `Optional(19)` is not equal to `Optional(20)`, `0.3167` is not equal to `0.3333`. The optimized package was compiled on the same machine at that time. Runs alone and on BASE: see below when they are done.

Failed test run alone on COMMIT, twice: passed both times.

## 4. Packages

`Devkit/desktop/package.sh` (release, static Swift libraries, thin LTO): builds on COMMIT and on BASE.

## 5. PICTURES

From the two packages, `--size 480x320`, saved at the default scale 2 (960 x 640 pixels). The documents are in `pictures/`. docs/game2d.md does not exist, so they follow docs/game-core.md, the gallery and the tests.

- tiles-same-rows (three rows, each of one tile): BASE draws only the title, the map is missing. COMMIT draws the grass, dirt and water rows.
- tiled-csv-two-layers: BASE makes no picture. It stops with `tilemap castle: tile layer data must be an array`. COMMIT draws the ground layer and the five gems of the second layer over it.
- morph-order, 9 to 10: BASE shows "Order 0 of 20" at 0 s, then the letters of "Order" fade over each other at 0.05 to 0.2 s, and the 0 is there at once. COMMIT shows 9 at 0 s, a smaller faded 9 at 0.05 s, 9 and 10 almost invisible at 0.1 s, a dark grey 10 at 0.2 s. "Order" and "of 20" stay solid and only move. At 0.4 s both files are identical.
- morph-selected, 2 to 3: BASE shows a solid 3 in all five pictures. COMMIT shows 2 at 0 s, a faded 2 at 0.05 s, both almost invisible at 0.1 s, a dark grey 3 at 0.2 s. At 0.4 s both files are identical.
- morph-interrupted (not asked for: Follow, Following, and 0.05 s later Followings): BASE shows a solid "ing" at once. COMMIT keeps "ing" hidden at 0 s and fades it in at 0.05 and 0.1 s. At 0.4 s both show Followings.

## 6. The failed test on COMMIT and BASE

ScenePhysicsTests.testAppearanceCommandsAndFixedTicksStayWithTheRightScene failed once, in the complete run while the package was compiling next to it. It did not fail again:

- alone, 25 runs on COMMIT and 25 on BASE, idle machine: 0 failed
- alone, 40 runs on COMMIT and 40 on BASE, next to six busy loops: 0 failed
- all LoomDesktopTests classes S to Z (642 tests), 3 runs on COMMIT and 3 on BASE, both at once: 0 failed

So main was not seen failing either. The cause is not known. The change does not touch the 3D scene code.

## 7. EXTRA, media-grid-fling

`xvfb-run -s '-screen 0 1920x1440x24' ./LoomDesktop --bench media-grid-fling --frames 240`, packages, idle machine, BASE and COMMIT in turns, three times each. `painted` in the report: BASE 240, 240, 240 of 240. COMMIT 240, 240, 240 of 240. The expected 131 of 240 did not appear on either, so this says nothing about a change in that number. The task does not say how 131 was measured.

## 8. Newer branch head 56505d1

Root tests build. TextMorphStepsTests with the added line: 10 run, 0 failed. Nothing else was run on 56505d1.

## Not run

- The two skipped root tests (CommandOutputFileTests) say `loomc is not built beside the test bundle`. They were skipped again on 56505d1 although `.build/debug/loomc` exists.
- The complete suites on BASE. macOS and Windows. Tests/*.py checks of the workflow. No COST was asked for.
