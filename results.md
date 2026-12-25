# carry: results

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (download.swift.org is blocked here), Rust 1.100.0.

## 1. Compile
- 980e8b15 (flights), debug: the Rust library compiles (`cargo build --locked --lib --features capture`), the LoomDesktop module compiles. The test target does not: `swift build --build-tests` reports 2 errors, both in SceneCarryTests.swift (lines 108 and 172), "ambiguous use of 'loom_host_redraw()'". Log: logs/compile-980e8b15.txt.
- Fix on check-carry-2: `RenderWindows.current.redraw()` in both places. Reason: the test imports CLoomHost and LoomDesktop, both have a function of this name; the one of LoomDesktop does exactly this call.
- Release of 980e8b15 and the debug build of 3d4908ee: running, not finished when this was written.
