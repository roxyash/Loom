# apps: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 16 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## 1. Compile: does check-wheel-4 compile? The sources yes, the tests no, one error at two places
- check-wheel-4 = c2f5b6a5 (contains check-wheel-3 = 3ebe28bb). The host library (`cargo rustc --release --locked --lib --crate-type cdylib --features capture`) and all Swift sources of Devkit/desktop compile, debug, without an error.
- The test target does not: SceneCarryTests.swift lines 245 and 262, `play(grid, ...)` gets a String where it now wants an Opening. Log: logs/compile-check-wheel-4.txt.
- Fix: check-apps-1, `play(alone(grid), ...)` at both places, no expectation changed. Whether the test target is then free of errors follows with the next push.
- 3ebe28bb alone was not built.
