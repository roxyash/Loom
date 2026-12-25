# KEY wall, results on x86_64 (newest first)

## 1. Compiles
Commit 1170c5e7 (`check-wall-1`) = 9b9f882e plus Cargo.lock only. 9b9f882e needs no change in code. The lock gains the one package loom_x11_surface and two dependency lines of the host crate (gpui_renderer_wgpu, already in the lock, and loom_x11_surface).
Command: `prepare.sh check-wall-1 wall`. Swift 6.2.3 from the docker image swift:6.2.3-noble (download.swift.org is blocked here), Rust 1.100.0, 4 cores, Ubuntu 24.04.
