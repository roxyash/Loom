# KEY ready: the finished pieces of #1384 on main b692297d, newest first

Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## State 16:25 UTC
- Package of main b692297d: building since 16:09. The Rust library is done, Swift is running.
- **main b692297d does not compile on Linux**: LayerHostSlot.swift of LoomUI uses LoomLayerHost.contentSlot, which the portable host does not have. 5985f907, the commit right after it in main, adds the one line. All build trees here get that line as a throwaway patch (tools/linux-build-5985f907.patch), the same on every side; the branches stay on b692297d without it.
- check-ready-boxes, check-ready-again, check-ready-search and check-ready-all are put together. The Rust part of boxes compiles, the Swift parts are not compiled yet, nothing is counted.
- Rust library tests of boxes: 929 listed, 910 passed, 18 ignored, 1 failed (a_growing_photo_is_read_once_and_a_jump_reads_what_is_needed, "media job timed out", a limit of 2 s, load 15 on 4 cores). It is to be repeated alone, also on main.
- The mark patch did not apply to window.rs of b692297d any more: tools/mark-b69.patch does the same.
