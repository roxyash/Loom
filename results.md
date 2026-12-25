# cheap: four small commits for a painted frame of an animated change

Branch `check-cheap-0` = 06d98061 on main ce0d1e34. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0.

## 1. Compile

- 06d98061 compiles: all Swift modules of `Devkit/desktop` with all tests, debug, `swift build --build-tests -Xswiftc -gnone`, no compiler error, no warning in the four changed files. No fix was needed. Linking waits for the Rust host library, which is still being built.

Linked with the host library (Devkit/gpui, release, thin LTO, feature capture, no patch): `Build complete`, 129 s.

## 1b. Suite Devkit/desktop, complete, 06d98061

3542 run, 2 skipped, 0 failed (`scripts/suite.sh ~/r/tree-test/Devkit/desktop desk0 2`, every listed test, two processes side by side, a Release build beside them). Swift Package without PlatformServices, so HostInputTests and LinuxPortalTests are not part of it.
