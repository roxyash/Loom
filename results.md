# KEY thread, results on x86_64 (newest first)

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0.

## 1a. The Rust library compiles

92c876b0 (`check-thread-0`) compiles as it is, no fix needed: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui. The lock file is right as well (--locked). Warnings: logs/warnings.txt.
