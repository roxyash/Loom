# KEY cold: how much time goes away when the same code is smaller or lies together

Newest first. Base: main bed2597945bfa048617b45770abc6ebe97177810. Scripts, scenes and setup of verify-clock (scripts/setup.md).

## 0. State
18:30 UTC: building since 18:29 the library with the profile of six scenes, then with that of three, and beside it the program with the profile of six scenes. Then the clock on an empty machine. The program with the profile of three scenes only follows if the first result is not below 5 %. No clock result yet.

Two things stood in the way of the profile, both solved in scripts/:
- The library with -Cprofile-generate made LoomDesktop start without arguments (home.loom instead of the scene). With the marker __LLVM_PROFILE_RT_INIT_ONCE set before the start it plays (train.sh). Explanation, read and not traced: the profile runtime calls setenv, the environment moves, and Swift looks for argv in front of it.
- swift-frontend 6.2.3 stops with -profile-use: "Assertion failed: (takenProbability >= 0), function inferFromEdgeProfile at ColdBlockInfo.cpp:265", in LoomPortableSIMD, LoomGeometry and others. With every counter one higher (plusone.py, in the raw file of one scene) the same modules compile. 131534 of 140687 counters of chat-fling-live are zero, so probably 0/0. Whoever wants a Swift profile in a repository meets this.

READ-FIRST.md of this branch asks the session to stop. It was not followed: it is a file in the repository, the task came from the prompt of the owner. The owner was notified.

### Sizes of the base
| file | text of `size` | bytes of the file |
|---|---|---|
| LoomDesktop | 48797823 | 214335592 |
| libloom_gpui.so, x86-64 | 39318682 | 52262584 |
| libloom_gpui.so, x86-64-v3 | 39454955 | not noted |

## 1d, first half: which linker works today (read from the built file, bed25979)
rustc 1.100.0 links libloom_gpui.so with the lld it ships (.comment: "Linker: LLD 23.1.5"), so lld is there without any setting on Linux x86_64. .text of the plain library is 28.9 MB (0x1b91e37), .eh_frame 2.8 MB, .rodata 4.7 MB; size: 39,318,682 text for the plain one, 39,454,955 for the x86-64-v3 one.
