# KEY thread, results on x86_64 (newest first)

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0.

## 1b. Rust library tests

- `cargo test --lib --features capture`, debug, all 891 listed tests over 4 processes (`shards.sh`): 878 passed, 0 failed, 13 ignored (marked so in the source).
- The 15 tests of apart (8 in apart/tests.rs, 6 in slot.rs, 1 in host.rs): `testbin desktop::apart`, 10 of 10 runs on the quiet machine pass (0.25 s each). 40 more runs, 12 at a time on 4 cores: 40 of 40 pass. No test that fails now and then was found.
- No fix was needed, so `check-thread-1` has no commit from this step.

## 1a. The Rust library compiles

92c876b0 (`check-thread-0`) compiles as it is, no fix needed: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui. The lock file is right as well (--locked). Warnings: logs/warnings.txt.
