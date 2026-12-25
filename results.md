# KEY cold: how much time goes away when the same code is smaller or lies together

Newest first. Base: main bed2597945bfa048617b45770abc6ebe97177810. Scripts, scenes and setup of verify-clock (scripts/setup.md).

## 0. State
19:55 UTC: building fat LTO, ICF, the section prefixes, the ordering files, -Osize, the program with a section per function and the Swift profile of the three other scenes. After them one more run of the clock over all of these.

Two things stood in the way of the profile, both solved in scripts/:
- The library with -Cprofile-generate made LoomDesktop start without arguments (home.loom instead of the scene). With the marker __LLVM_PROFILE_RT_INIT_ONCE set before the start it plays (train.sh). Explanation, read and not traced: the profile runtime calls setenv, the environment moves, and Swift looks for argv in front of it.
- (the way that worked in the end is scripts/weigh.py, plusone.py only leads to the next assertion, ColdBlockInfo.cpp:242, a count below zero) swift-frontend 6.2.3 stops with -profile-use: "Assertion failed: (takenProbability >= 0), function inferFromEdgeProfile at ColdBlockInfo.cpp:265", in LoomPortableSIMD, LoomGeometry and others. With every counter one higher (plusone.py, in the raw file of one scene) the same modules compile. 131534 of 140687 counters of chat-fling-live are zero, so probably 0/0. Whoever wants a Swift profile in a repository meets this.

READ-FIRST.md of this branch asks the session to stop. It was not followed: it is a file in the repository, the task came from the prompt of the owner. The owner was notified.

### Sizes of the base
| file | text of `size` | bytes of the file |
|---|---|---|
| LoomDesktop | 48797823 | 214335592 |
| libloom_gpui.so, x86-64 | 39318682 | 52262584 |
| libloom_gpui.so, x86-64-v3 | 39454955 | not noted |

## 1a, 1b, 1c and 2, first run: only the profile of the Rust library stands out of the noise
`scripts/turns.sh first 5 media-grid-fling,media-grid-zoom,search-typing main main-both main-swift-all main-use-all main-cgu1 main-some-s main-all-s main-opt2`, cores 2 and 3. The builds were stopped with SIGSTOP during it (scripts/builds.sh). Raw: data/first.

| scene | side | rounds | mean, ms | to base | median, ms | to base | all threads, ms | to base |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | both profiles | 5 | 2.233 | 0.867 (0.651 to 1.029) | 1.931 | 0.854 (0.611 to 1.068) | 28.329 | 1.007 (0.814 to 1.084) |
| media-grid-fling | again | 5 | 2.608 | 0.988 (0.889 to 1.070) | 2.320 | 0.964 (0.868 to 1.091) | 28.746 | 0.991 (0.942 to 1.048) |
| media-grid-fling | 1a s for everything | 5 | 2.785 | 1.069 (1.033 to 1.265) | 2.428 | 1.059 (1.001 to 1.285) | 29.047 | 1.015 (0.985 to 1.124) |
| media-grid-fling | 1b opt-level 2 | 5 | 2.413 | 0.969 (0.792 to 1.087) | 2.044 | 0.954 (0.755 to 1.125) | 27.373 | 0.979 (0.864 to 1.067) |
| media-grid-fling | base | 5 | 2.641 | 1.000 (1.000 to 1.000) | 2.357 | 1.000 (1.000 to 1.000) | 28.614 | 1.000 (1.000 to 1.000) |
| media-grid-fling | Swift profile, six scenes | 5 | 2.561 | 0.969 (0.852 to 1.351) | 2.257 | 0.958 (0.850 to 1.468) | 27.052 | 0.948 (0.921 to 1.231) |
| media-grid-fling | 1c codegen-units 1, thin LTO | 5 | 2.542 | 0.962 (0.929 to 1.060) | 2.228 | 0.945 (0.910 to 1.048) | 28.301 | 0.997 (0.973 to 1.122) |
| media-grid-fling | 1a s for wgpu, naga, ash, X11, Wayland | 5 | 2.827 | 1.062 (0.978 to 1.274) | 2.528 | 1.062 (0.979 to 1.310) | 29.511 | 1.039 (1.013 to 1.150) |
| media-grid-fling | Rust profile, six scenes | 5 | 2.299 | 0.870 (0.789 to 1.074) | 1.927 | 0.811 (0.737 to 1.107) | 28.276 | 0.985 (0.960 to 1.105) |
| media-grid-zoom | base | 5 | 4.522 | 1.000 (1.000 to 1.000) | 4.237 | 1.000 (1.000 to 1.000) | 55.317 | 1.000 (1.000 to 1.000) |
| media-grid-zoom | both profiles | 5 | 4.283 | 0.938 (0.892 to 1.081) | 4.013 | 0.914 (0.875 to 1.065) | 55.126 | 0.997 (0.950 to 1.114) |
| media-grid-zoom | 1b opt-level 2 | 5 | 4.706 | 0.984 (0.961 to 1.147) | 4.409 | 0.973 (0.960 to 1.176) | 56.237 | 0.973 (0.959 to 1.130) |
| media-grid-zoom | 1c codegen-units 1, thin LTO | 5 | 4.645 | 1.004 (0.950 to 1.132) | 4.264 | 0.989 (0.914 to 1.116) | 56.334 | 1.007 (0.971 to 1.108) |
| media-grid-zoom | again | 5 | 4.417 | 0.977 (0.912 to 1.040) | 4.134 | 0.976 (0.902 to 1.024) | 54.626 | 0.977 (0.949 to 1.044) |
| media-grid-zoom | Swift profile, six scenes | 5 | 4.359 | 0.956 (0.903 to 1.162) | 4.206 | 0.947 (0.900 to 1.143) | 54.272 | 0.979 (0.933 to 1.138) |
| media-grid-zoom | Rust profile, six scenes | 5 | 4.312 | 0.923 (0.835 to 1.054) | 4.081 | 0.907 (0.811 to 1.070) | 54.477 | 0.949 (0.913 to 1.098) |
| media-grid-zoom | 1a s for everything | 5 | 4.823 | 1.069 (0.900 to 1.087) | 4.585 | 1.039 (0.887 to 1.123) | 56.121 | 0.994 (0.873 to 1.033) |
| media-grid-zoom | 1a s for wgpu, naga, ash, X11, Wayland | 5 | 4.549 | 0.990 (0.971 to 1.166) | 4.319 | 1.004 (0.920 to 1.134) | 55.518 | 0.986 (0.959 to 1.127) |
| search-typing | 1a s for everything | 5 | 3.588 | 1.071 (0.975 to 1.213) | 2.837 | 1.050 (0.940 to 1.267) | 10.551 | 1.018 (0.947 to 1.079) |
| search-typing | 1c codegen-units 1, thin LTO | 5 | 3.601 | 0.985 (0.832 to 1.157) | 2.886 | 0.956 (0.815 to 1.238) | 10.899 | 1.000 (0.898 to 1.074) |
| search-typing | 1a s for wgpu, naga, ash, X11, Wayland | 5 | 3.241 | 0.990 (0.909 to 1.000) | 2.573 | 0.960 (0.876 to 1.058) | 10.233 | 0.985 (0.938 to 0.992) |
| search-typing | Swift profile, six scenes | 5 | 3.611 | 1.053 (0.904 to 1.261) | 3.000 | 1.078 (0.885 to 1.350) | 11.009 | 1.051 (0.943 to 1.143) |
| search-typing | Rust profile, six scenes | 5 | 3.302 | 0.911 (0.835 to 1.041) | 2.585 | 0.890 (0.818 to 1.103) | 10.728 | 0.972 (0.915 to 1.038) |
| search-typing | base | 5 | 3.255 | 1.000 (1.000 to 1.000) | 2.649 | 1.000 (1.000 to 1.000) | 10.478 | 1.000 (1.000 to 1.000) |
| search-typing | both profiles | 5 | 2.921 | 0.937 (0.799 to 1.041) | 2.237 | 0.907 (0.735 to 1.119) | 9.794 | 1.001 (0.895 to 1.032) |
| search-typing | again | 5 | 3.350 | 1.009 (0.906 to 1.067) | 2.631 | 1.036 (0.906 to 1.047) | 10.351 | 0.987 (0.934 to 1.039) |
| search-typing | 1b opt-level 2 | 5 | 3.585 | 1.028 (0.981 to 1.204) | 2.839 | 0.995 (0.941 to 1.272) | 10.677 | 1.027 (0.979 to 1.094) |

- The Rust profile again: 0.87, 0.92, 0.91, after 0.84, 0.93, 0.90 in section 1f.
- With the Swift profile on top (both): 0.87, 0.94, 0.94. No gain over the Rust one that can be seen. The Swift profile alone: 0.97, 0.96, 1.05, single rounds from 0.85 to 1.35, so nothing is shown for it.
- opt-level s for everything makes the library the smallest of all and the main thread slower in all three medians (1.07 each). Smaller alone is not the answer.
- codegen-units 1, opt-level 2 and s for the wgpu group: every median within 0.96 to 1.06, both signs, and the base against itself has single rounds from 0.89 to 1.07. No gain shown, a small one is not excluded.
- This run was less quiet than the first, the spread of single rounds is up to 0.65 to 1.35.

| library | .text, bytes | built in |
|---|---|---|
| base | 29068295 | 5 min 27 s, alone |
| 1a s for everything | 19698327 | 548 s |
| 1a s for the wgpu group | 27611063 | 551 s |
| 1b opt-level 2 | 28163175 | 569 s |
| 1c codegen-units 1, thin LTO | 26028471 | 689 s |
| Rust profile, six scenes | 24116231 | see 1f |

The times of the variants were taken beside a Swift build. LoomDesktop: .text 40049749 in the base, 44982309 with the Swift profile (built in 2560 s beside the Rust builds). The Swift profile is the changed one of scripts/weigh.py: counts times 2^20 plus small weights, 170 never run functions without a record.

Misses of the same variants, resting steps 20 to 24 of the fling (`scripts/miss.sh`), main thread, per step:

| variant | M instructions | I1 misses | code not in 2 MB | data not in 2 MB |
|---|---|---|---|---|
| base | 3.990 | 71245 | 16373 | 19122 |
| both profiles | 3.658 | 50194 | 14443 | 19185 |
| Rust profile, six scenes | 3.806 | 58362 | 14461 | 18648 |
| Swift profile, six scenes | 3.991 | 64129 | 16903 | 26466 |
| 1c codegen-units 1 | 3.919 | 67241 | 15740 | 19108 |
| 1a s for everything | 4.241 | 70455 | 16375 | 19103 |

- s for everything takes a third of .text away, but the step fetches as many lines of code as before (16375 and 16373) and runs 6 % more instructions. What it saves is code that a step does not run.
- The Swift profile alone shows many more data misses than the same program in "both". Probably a photo arrived in one of its five steps (verify-clock saw that too), so do not read its data column.

## 1f. Rust library with a profile: main thread 7 to 16 % below the base, also with a profile that never saw the scene
Program and everything else are the same files as in the base, only the x86-64-v3 library differs. `scripts/turns.sh rust-profile 5 media-grid-fling,media-grid-zoom,search-typing main main-use-all main-use-other`, cores 2 and 3, nothing beside it. "again" is the base a second time = the noise. Raw: data/rust-profile. Ratios are the median of the ratios of one round (least to greatest).

| scene | side | rounds | mean, ms | to base | median, ms | to base | all threads, ms | to base |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | base | 5 | 3.344 | 1.000 (1.000 to 1.000) | 3.032 | 1.000 (1.000 to 1.000) | 32.594 | 1.000 (1.000 to 1.000) |
| media-grid-fling | again | 5 | 3.288 | 0.975 (0.912 to 1.129) | 2.991 | 0.986 (0.900 to 1.153) | 32.444 | 0.994 (0.938 to 1.067) |
| media-grid-fling | profile of the other three | 5 | 2.875 | 0.915 (0.803 to 0.953) | 2.614 | 0.909 (0.785 to 0.935) | 31.583 | 0.995 (0.940 to 1.016) |
| media-grid-fling | profile of six | 5 | 2.869 | 0.843 (0.821 to 0.927) | 2.608 | 0.816 (0.787 to 0.916) | 31.986 | 0.965 (0.939 to 1.008) |
| media-grid-zoom | base | 5 | 5.243 | 1.000 (1.000 to 1.000) | 5.015 | 1.000 (1.000 to 1.000) | 59.449 | 1.000 (1.000 to 1.000) |
| media-grid-zoom | profile of six | 5 | 4.729 | 0.927 (0.901 to 0.988) | 4.479 | 0.920 (0.885 to 0.984) | 59.155 | 0.996 (0.968 to 1.039) |
| media-grid-zoom | again | 5 | 5.241 | 0.990 (0.953 to 1.028) | 4.954 | 0.985 (0.964 to 0.998) | 60.050 | 0.997 (0.973 to 1.010) |
| media-grid-zoom | profile of the other three | 5 | 4.748 | 0.919 (0.860 to 0.950) | 4.522 | 0.902 (0.860 to 0.954) | 58.471 | 0.982 (0.954 to 1.014) |
| search-typing | profile of six | 5 | 3.872 | 0.896 (0.839 to 1.024) | 3.162 | 0.893 (0.803 to 0.979) | 11.876 | 0.953 (0.901 to 1.090) |
| search-typing | profile of the other three | 5 | 3.858 | 0.928 (0.896 to 1.003) | 3.240 | 0.925 (0.850 to 0.982) | 11.832 | 0.968 (0.948 to 1.032) |
| search-typing | again | 5 | 4.198 | 0.987 (0.898 to 1.087) | 3.563 | 1.025 (0.840 to 1.092) | 12.215 | 0.979 (0.919 to 1.060) |
| search-typing | base | 5 | 4.144 | 1.000 (1.000 to 1.000) | 3.468 | 1.000 (1.000 to 1.000) | 12.109 | 1.000 (1.000 to 1.000) |

- The noise is large: base against itself lies between 0.90 and 1.13 in single rounds, its medians 0.975 to 0.99. So the gain is there in all six rows, but its size is known only to a few percent.
- "profile of the other three" was trained on chat-fling-live, sticker-grid-fling and chat-stream-burst only. It gains nearly the same, so the bench was not learnt by heart.
- A profile also changes inlining and loops, so this is not yet proof that the place of the code is the cause. Instructions and misses of it follow.

| library | .text | `size` text |
|---|---|---|
| base | 0x1bb8c07 = 29068295 | 39454955 |
| profile of six | 0x16ffc07 = 24116231 | 35012701 |
| profile of the other three | 0x16a6527 = 23749927 | 34645497 |

Resting steps 20 to 24 of the fling, simulated caches (`scripts/miss.sh`), main thread, per step:

| library | M instructions | I1 misses | code not in 2 MB | data not in 2 MB |
|---|---|---|---|---|
| base | 3.990 | 71245 | 16373 | 19122 |
| profile of six | 3.806 | 58362 | 14461 | 18648 |
| profile of the other three | 3.811 | 58077 | 14424 | 18984 |

4.6 % fewer instructions, 18 % fewer misses of the first level, 12 % fewer lines of code from beyond 2 MB. The time falls by more than the instructions, but how much of it comes from the place of the code and how much from better code is not separated by this.

Built in about 7.5 (beside the Swift build) and 5 minutes. Profile file: 49 MB.

## 5. Data of a resting step: what is walked through although little changed (base bed25979)
`scripts/miss.sh main` = cache.sh media-grid-fling 20 5, then `scripts/data.py 5 FILE`; raw: data/cache/main.txt and main-data.txt. Lines of 64 bytes per step that were not in 2 MB, main thread, five resting steps, all scenes' other steps not looked at. Builds ran beside the simulation (it counts, it does not time). Base: 3.990 M instructions, 16373 lines of code, 19122 lines of data (verify-clock had 13412 of data for 5713b46a, so main is dearer here). A line count is not a time.

| | lines | structure | where | what the step does with it |
|---|---|---|---|---|
| 1 | 2609 | the tree of Element, one object after the other | Painter.look, Devkit/desktop/Sources/LoomDesktop/Painter.swift:503, reads renderObject (Sources/LoomCore/Runtime.swift:894; 605 own, 585 retain) and styleStamp (Runtime.swift:773; 609); hasChildren (PaintOrder.swift:2; 295), effectiveForeground (Runtime.swift:1093; 211), frame (207), children (97 retain) | each drawn element is asked for its kept look and stamp, a few bytes per object, each object on lines of its own |
| 2 | 1542 | all media of the document, `store.items` | retire_idle 913, retire_soft 171, extract_if 172 and shrink_unseen 286: Devkit/gpui/src/desktop/media.rs:775 and 808, called from sweep, media.rs:831 | every picture ever opened, painted or not, in every frame: painted flag, idle count, two hash tables. The sum over can_shrink goes through all of them a second time |
| 3 | 1183 | the whole primitive lists of the scene | PaintedFrame::record, gpui e66a0f5, crates/gpui/src/scene/painted_frame.rs:29, called at crates/gpui_renderer_wgpu/src/wgpu_renderer.rs:2121 | copies shadows, quads, sprites and the rest of the scene so that the next frame can be compared with it. In the pinned fork, so not ours to change here |
| 4 | 851 | children lists again | LoomHeaderPins.mayHoldHeader, Sources/LoomCore/PinnedHeader.swift:35, from Painter.showsPlainly, Painter.swift:524 | asks for every transparent element if one of its children is a header, by a hash lookup per child |
| 5 | 786 | the items of the frame before | Stage::replay, Devkit/gpui/src/desktop/stage/replay.rs:105 (626 own, 160 in the `any` before the loop) | reads the old items and writes them moved into the new frame, also when the move is zero |
| 6 | 662 | RowRecording of every row on the screen | Painter.replay, Devkit/desktop/Sources/LoomDesktop/RowReplay.swift:127 | checks pictures, notes and blocks of each row, then keeps each of them again |
| 7 | 380 | the table of rows | Painter.row, RowReplay.swift:68 | one hash lookup and one object per row |
| 8 | 351 and 185 of retain | elements that are not replayed | Painter.drawOnce, Painter.swift:704 | the ordinary walk |
| 9 | 348 | instance buffer of the renderer | write_instances_with_paths, gpui_renderer_wgpu/src/wgpu_renderer.rs:3229 | copies the primitives into the mapped buffer. In the pinned fork |
| 10 | 230 | the damage of the frame | FrameDamage::advance, crates/gpui/src/scene/damage.rs:214 | compares with the frame before. In the pinned fork |

Together about 9,100 of 19,122 lines. The rest is spread: malloc_consolidate 288, free 231, the driver about 1,130 in all. Not measured: whether taking one of them out shows on the clock.

## 1d, first half: which linker works today (read from the built file, bed25979)
rustc 1.100.0 links libloom_gpui.so with the lld it ships (.comment: "Linker: LLD 23.1.5"), so lld is there without any setting on Linux x86_64. .text of the plain library is 28.9 MB (0x1b91e37), .eh_frame 2.8 MB, .rodata 4.7 MB; size: 39,318,682 text for the plain one, 39,454,955 for the x86-64-v3 one.
