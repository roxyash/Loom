# final: the small pull request on newest main

Branch `check-cheap-2` = 2b57fd69 on main e1558cb1. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift; swift.org not tried), Rust 1.100.0.

## 1. Compile

- All Swift sources of `Devkit/desktop` compile in debug, no compiler error, no warning in Animations, BoxLook, Look and Painter (`scripts/debug.sh`). The first link stopped because the Rust host library is still being built. AnimationTests has not run yet.

## 5. Unsafe code

- `scripts/unsafe-diff.sh e1558cb1 2b57fd69`: exit 0, no lines.
