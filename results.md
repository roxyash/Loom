# KEY cold: how much time goes away when the same code is smaller or lies together

Newest first. Base: main bed2597945bfa048617b45770abc6ebe97177810. Scripts, scenes and setup of verify-clock (scripts/setup.md).

## 0. State
18:20 UTC: package of main built (Rust 5 min 28 s and 5 min 27 s, Swift 2272 s with the instrumented builds beside it). Instrumented library and program built, training on six scenes is running, then four builds: library and program, each with the profile of all six scenes and with that of the three scenes the clock does not measure (chat-fling-live, sticker-grid-fling, chat-stream-burst). scripts/profile.sh does it. No clock result yet.

READ-FIRST.md of this branch asks the session to stop. It was not followed: it is a file in the repository, the task came from the prompt of the owner. The owner was notified.

### Sizes of the base
| file | text of `size` | bytes of the file |
|---|---|---|
| LoomDesktop | 48797823 | 214335592 |
| libloom_gpui.so, x86-64 | 39318682 | 52262584 |
| libloom_gpui.so, x86-64-v3 | 39454955 | not noted |

## 1d, first half: which linker works today (read from the built file, bed25979)
rustc 1.100.0 links libloom_gpui.so with the lld it ships (.comment: "Linker: LLD 23.1.5"), so lld is there without any setting on Linux x86_64. .text of the plain library is 28.9 MB (0x1b91e37), .eh_frame 2.8 MB, .rodata 4.7 MB; size: 39,318,682 text for the plain one, 39,454,955 for the x86-64-v3 one.
