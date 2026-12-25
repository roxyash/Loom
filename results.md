# notes: check-notes-0 (96373ede) on main 82acdb12

Newest first. Machine: x86_64, 4 cores, Ubuntu 24.04, Swift 6.2.3 of the image swift:6.2.3-noble, Rust 1.100.0.

## 1. Compile (13:02 UTC)
- Rust, debug with tests, `cargo test --locked --lib --features capture --no-run`: 96373ede compiles as it is, no error.
- `carry` tests on 96373ede: 11 pass, 3 FAIL, all at stage/carry.rs:946 (assert_same): `a_carried_grid_is_the_grid_that_would_be_painted`, `a_grid_interrupted_at_any_moment_stays_where_it_would_be_painted`, `a_photo_that_arrives_during_a_flight_is_shown`. The photo of a tile keeps its old width and height while the tile changes its size.
- The code was wrong, not the tests. `Carry::place` looks up the flight with the number of the NEXT new part. When a postponed part is painted late, its own Enter took the flight of its first child, and `enter` then ignored it because it only resumes the known part. Fix: d5d9531b on `check-notes-1`, one line. After it: 14 of 14 `carry` tests pass.
- Swift, `swift build --build-tests` (debug): the program itself compiles on 96373ede without an error. The TEST target does not: Tests/LoomDesktopTests/SceneCarryTests.swift:108 and :172, `error: ambiguous use of 'loom_host_redraw()'` (one candidate in LoomDesktop/RenderWindow.swift:87, one in CLoomHost). Correction: an earlier push of this file said Swift compiles without an error; the test target had not been reached then, because the library was missing. Fix: `CLoomHost.loom_host_redraw()` in both lines, a test change only. Being built now.
