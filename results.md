# notes: check-notes-0 (96373ede) on main 82acdb12

Newest first. Machine: x86_64, 4 cores, Ubuntu 24.04, Swift 6.2.3 of the image swift:6.2.3-noble, Rust 1.100.0.

## 3. media-grid-zoom: only 12 of 240 steps move, the goal is NOT reached
Packages: main 82acdb12, main2 = the same package copied, carry 7de3d2e9, notes 20bb57fd.

Counts, `count.sh notes:media-grid-zoom carry:media-grid-zoom` and `count.sh main:media-grid-zoom main2:media-grid-zoom`, table by tools/changes.py. M user instructions of the main thread. Changes = mean of the 10 dearest steps of main (2, 26, 50, 51, 74, 122, 146, 194, 218, 234), next = mean of the steps after them, p99 = third largest.

| package | mean of 240 | median | changes | next | p99 | max (step 50) |
|---|---|---|---|---|---|---|
| main | 12.661 | 12.065 | 32.343 | 16.251 | 39.83 | 46.52 |
| main2 | 12.665 | 12.070 | 32.375 | 16.216 | 39.87 | 46.54 |
| carry | 12.484 | 11.212 | 31.427 | 13.117 | 40.17 | 52.36 |
| notes | 12.373 | 11.256 | 31.552 | 13.328 | 40.05 | 50.94 |

- mean of notes: 2.3 % under main. Not far under it.
- max: 9.5 % ABOVE main (step 50), p99 0.6 % above main. Main against main2: 0.03 to 0.1 %.
- The ten steps are not all column changes: 51 and 234 are among them, 98 and 170 are not.

Pictures, `pair.sh media-grid-zoom 26,64,140 main main+ carry notes`, beside running counts:
- main+ against main: 240 of 240 equal.
- notes against main: 239 of 240 equal, step 74 differs. carry against main: 239 of 240 equal, step 2 differs. Size of the two differences not known yet (their raw pictures were not kept), both are painted steps (a), both are column changes. To be repeated.
- moved steps: notes 12 (m), 227 a, 1 i. carry the same. The moved ones are 50 to 59 and 71, 72 or next to them, see shots/*.sums. All other steps are painted because a redraw was asked for. The cause is being looked for: far more steps than the wheel steps and the photos explain.

## 2. Tests, code of check-notes-1
- `cargo test --lib --features capture` on d5d9531b: 852 passed, 0 failed, 13 ignored (342.91 s beside three builds). `a_sound_is_decoded_once_and_broken_data_is_not_kept`, known to fail on main, passes here.
- The five commits of check-carry-2 (7de3d2e9) are cherry-picked: the notes port keeps the same causes that end a kept scene. One conflict, `Painter.fly`, solved by hand. State now: 20bb57fd. Because of this the package `carry` in this file is check-carry-2 (7de3d2e9), not 3d4908ee: so the two differ only in the notes.
- SceneCarryTests on 20bb57fd (debug, one process for each test): 5 of 5 pass, carried pictures equal painted ones.
- Complete suite of Devkit/desktop's LoomDesktopTests on 20bb57fd, debug, in two processes beside two Release builds: 3532 tests, 2 skipped, 1 failure: `DesktopStageTests.testATurnedPictureAndAFadeReachTheScreen` (DesktopStageTests.swift:3129, 56 instead of 128 +/- 40). Alone twice, with the machine still loaded (load 11 on 4 cores), it fails both times with 85 and 170 instead of 128. The test reads a fade of real time after 0.1 s, so a busy machine is a likely cause, but that is not shown yet: it will be repeated on the idle machine, and on main if it still fails.
- SurfaceLifecycleTests and WindowsClipboardTests (13 tests), and the root suite: not run.

## 1. Compile (13:02 UTC)
- Rust, debug with tests, `cargo test --locked --lib --features capture --no-run`: 96373ede compiles as it is, no error.
- `carry` tests on 96373ede: 11 pass, 3 FAIL, all at stage/carry.rs:946 (assert_same): `a_carried_grid_is_the_grid_that_would_be_painted`, `a_grid_interrupted_at_any_moment_stays_where_it_would_be_painted`, `a_photo_that_arrives_during_a_flight_is_shown`. The photo of a tile keeps its old width and height while the tile changes its size.
- The code was wrong, not the tests. `Carry::place` looks up the flight with the number of the NEXT new part. When a postponed part is painted late, its own Enter took the flight of its first child, and `enter` then ignored it because it only resumes the known part. Fix: d5d9531b on `check-notes-1`, one line. After it: 14 of 14 `carry` tests pass.
- Swift, `swift build --build-tests` (debug): the program itself compiles on 96373ede without an error. The TEST target does not: Tests/LoomDesktopTests/SceneCarryTests.swift:108 and :172, `error: ambiguous use of 'loom_host_redraw()'` (one candidate in LoomDesktop/RenderWindow.swift:87, one in CLoomHost). Correction: an earlier push of this file said Swift compiles without an error; the test target had not been reached then, because the library was missing. Fix: `CLoomHost.loom_host_redraw()` in both lines, a test change only. Being built now.
