# KEY boxes: a box right under an opaque photo is not drawn, newest first

Branch `check-boxes-0` = f0481c48 on main bed25979. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0.

## 1. Compile

f0481c48 compiles, no fix was needed: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui, 2 min 47 s.

## 1b. Rust library tests, f0481c48

`cargo test --lib --features capture` binary, debug, all 858 listed tests spread over 4 processes with `scripts/shards.sh`: 845 passed, 0 failed, 13 ignored (marked so in the source). The three new tests of the branch are among them.
