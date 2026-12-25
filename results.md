# KEY cold: how much time goes away when the same code is smaller or lies together

Newest first. Base: main bed2597945bfa048617b45770abc6ebe97177810. Scripts, scenes and setup of verify-clock (scripts/setup.md).

## 0. State
17:43 UTC: both Rust libraries of main are built (5 min 28 s and 5 min 27 s for all crates, 4 cores). Building since 17:42: the Swift part of main, and beside it the library with -Cprofile-generate and the program with -profile-generate. Order of the work: the profile (1f and the Swift one) comes first, because its result decides if the rest is done.

## 1d, first half: which linker works today (read from the built file, bed25979)
rustc 1.100.0 links libloom_gpui.so with the lld it ships (.comment: "Linker: LLD 23.1.5"), so lld is there without any setting on Linux x86_64. .text of the plain library is 28.9 MB (0x1b91e37), .eh_frame 2.8 MB, .rodata 4.7 MB; size: 39,318,682 text for the plain one, 39,454,955 for the x86-64-v3 one.
