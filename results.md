# cheap: four small commits for a painted frame of an animated change

Branch `check-cheap-0` = 06d98061 on main ce0d1e34. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0.

## 1. Compile

- 06d98061 compiles: all Swift modules of `Devkit/desktop` with all tests, debug, `swift build --build-tests -Xswiftc -gnone`, no compiler error, no warning in the four changed files. No fix was needed. Linking waits for the Rust host library, which is still being built.
