# KEY system, results (newest first)

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0. "system-0" is 369655e8 (`check-system-0`), "base" is 714606b8 (`check-send-3`).

## 1a. The Rust library compiles on Linux
system-0 compiles as it is, no fix: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui. The lock file of Devkit/gpui is right (--locked).
