# KEY cold: a megabyte of code for every step

verify-clock 7d2cb382 (section 3) found where the main thread's time is that the instructions don't show: a step comes every 10 to 20 ms and walks once through a lot of different code, so it runs from cold caches. In media-grid-fling, a resting step of 5713b46a: 1.455 M instructions, 16,320 lines of code (1 MB) and 13,412 lines of data that a second level cache of 2 MB doesn't hold any more. Two thirds of the code lines are libloom_gpui.so (stage, GPUI, wgpu), a third is Swift. Main thread 5.24 to 2.6 M instructions saved only 0.35 ms of 1.77. By that line about 1.1 ms of 1.42 are there without any instruction of ours, and GTK's whole step is 1.20.

So the question: **how much of the main thread's TIME goes away when the same code is smaller, or lies together, without a changed line of source?** Every scene and every condition of #1384 would gain from it at once.

The place for it exists: Devkit/desktop/package.sh sets thin LTO (`CARGO_PROFILE_RELEASE_LTO`), builds a second library for x86-64-v3 on Linux, and takes `LOOM_SWIFT_FLAGS`; Devkit/gpui/Cargo.toml has `[profile.release.package.gpui_renderer_cpu] codegen-units = 1`. So the maintainers do care for such settings there, with a line of explanation in Devkit/desktop/README.md.

Rules: README.md of this folder. Base: main bed25979 for the packages (its GTK program and its numbers are in verify-clock); if KEY clock has pushed the build of check-mix-2, use that as the second base. Take setup, `scripts/candidates.sh`, `cache.sh` and `noraster.sh` from verify-clock. Cores 2 and 3 for the clock and nothing beside it.

Each variant: the size of .text of libloom_gpui.so and of the program, main thread mean on the clock in the three scenes (media-grid-fling, media-grid-zoom, search-typing) with 5 rounds in turns with the base, instructions, misses of cache.sh in a resting step of the fling. Only the clock decides. Push the table after every variant.

1. Rust library, one at a time on the plain base:
   a. `opt-level = "s"` for everything, then only for the crates that run once per step and have no hot loops (wgpu, wgpu-core, wgpu-hal, naga, ash, the X11 and Wayland crates), with 3 for the rest.
   b. `opt-level = 2`.
   c. `codegen-units = 1` with thin LTO, then fat LTO.
   d. the linker: lld with `--icf=safe`, `-z keep-text-section-prefix`; and what lld is given by default today.
   e. a symbol ordering file: the functions of a step in the order in which they are first called, from callgrind or from `-Z`-free means (`--symbol-ordering-file` of lld; on the Mac the linker's `-order_file`, on Windows `/ORDER`: say what is the same on all three). One list from all six scenes, then check a scene that was not in the list.
   f. profile guided: `-Cprofile-generate`, the six scenes, `llvm-profdata merge` (component llvm-tools), `-Cprofile-use`. That splits cold parts off and orders the rest, so it is the upper limit for a to e. Train on three scenes and measure on the other three as well, otherwise the result only says that the bench was learnt by heart.
2. Swift: `-Osize` for LoomDesktop and LoomCore, one after the other; `-profile-generate` and `-profile-use` as the limit; the ordering file of the program.
3. The best of 1 and 2 together, then with the candidate of each scene.
4. What of it can live in a repository: a setting per crate in Cargo.toml, a flag in package.sh, a text file with an order that grows old, a profile file of some megabytes. For each: what does it cost in build time, what happens when the code moves on and the file is old, does it work on macOS and Windows too. The profile is a bound first of all, not a proposal.
5. Data: 13,412 lines per step. Which structures are walked through in a resting step although nothing changed (by function, from cache.sh)? The ten largest, with file and line. No code.

If the profile (1f with 2) gives less than 5 % on the clock, say so at once, stop there and write only point 5.

Results: verify-cold, code on check-cold-N, one commit for each setting that wins. Push after every finished step. Never open a pull request, never write in an issue.
