# final: the small pull request on newest main

Branch `check-cheap-2` = 2b57fd69 on main e1558cb1. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift; swift.org not tried), Rust 1.100.0.

## 1. Compile

- 2b57fd69 compiles and links in debug with all tests of `Devkit/desktop` (`scripts/debug.sh`, `Build complete`), no compiler error, no warning in Animations, BoxLook, Look, Painter and AnimationTests. The host library is Devkit/gpui of the same commit, release, feature capture, no patch (`scripts/rustplain.sh`).

## 1b. AnimationTests alone, 2b57fd69

123 run, 0 failed, 8.5 s (`scripts/suite.sh ~/r/tree-test/Devkit/desktop anim 1 '^LoomDesktopTests\.AnimationTests/'`). The two new tests are among them and pass (1.78 s and 0.02 s). A debug build of the root suite ran beside it.

## 2a. Suite Devkit/desktop, complete, 2b57fd69

3643 run, 3 skipped, 0 failed (`scripts/suite.sh ~/r/tree-test/Devkit/desktop desk 2`, every listed test, two processes side by side; debug builds ran beside them). testATurnedPictureAndAFadeReachTheScreen passed as well. Swift Package without PlatformServices, so HostInputTests and LinuxPortalTests are not part of it.

## 5. Unsafe code

- `scripts/unsafe-diff.sh e1558cb1 2b57fd69`: exit 0, no lines.
