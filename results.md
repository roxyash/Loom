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
