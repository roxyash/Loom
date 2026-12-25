# KEY send: a painted frame can go to another thread, newest first

Branch `check-send-0` = 202c13e5 on the zoom candidate e45ad74f. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0. Below "base" is e45ad74f and "send" is the last commit of `check-send-N`.

## 1b. Rust library tests, f93009ba

The test binary of `cargo test --locked --lib --features capture`, debug, all 872 listed tests spread over 4 processes (`scripts/shards.sh`): 859 passed, 0 failed, 13 ignored (marked so in the source). The carry tests of the Rust side are among them. The two new tests of `picture.rs` pass.

## 1. Compile

202c13e5 does not compile, 2 errors, one cause: `blend/soft.rs` still read the fields of EffectImage (`contents`, `texture`) from the picture of a tiled pattern, which is a `Picture` now. Fixed in `check-send-1` = f93009ba (3 lines, the image comes from `Picture::image()`). With it `cargo test --locked --lib --features capture --no-run` in Devkit/gpui builds. Both compile-time checks (Frame and text::Block are Send and Sync) hold.
