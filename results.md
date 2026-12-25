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

## 5. Data of a resting step: what is walked through although little changed (base bed25979)
`scripts/miss.sh main` = cache.sh media-grid-fling 20 5, then `scripts/data.py 5 FILE`; raw: data/cache/main.txt and main-data.txt. Lines of 64 bytes per step that were not in 2 MB, main thread, five resting steps, all scenes' other steps not looked at. Builds ran beside the simulation (it counts, it does not time). Base: 3.990 M instructions, 16373 lines of code, 19122 lines of data (verify-clock had 13412 of data for 5713b46a, so main is dearer here). A line count is not a time.

| | lines | structure | where | what the step does with it |
|---|---|---|---|---|
| 1 | 2649 | the tree of Element, one object after the other | Painter.look, Devkit/desktop/Sources/LoomDesktop/Painter.swift:503, reads renderObject (Sources/LoomCore/Runtime.swift:894; 605 own, 585 retain) and styleStamp (Runtime.swift:773; 609); hasChildren (PaintOrder.swift:2; 295), effectiveForeground (Runtime.swift:1093; 211), frame (207), children (97 retain), 40 more in Painter.look and draw were not split | each drawn element is asked for its kept look and stamp, a few bytes per object, each object on lines of its own |
| 2 | 1542 | all media of the document, `store.items` | retire_idle 913, retire_soft 171, extract_if 172 and shrink_unseen 286: Devkit/gpui/src/desktop/media.rs:775 and 808, called from sweep, media.rs:831 | every picture ever opened, painted or not, in every frame: painted flag, idle count, two hash tables. The sum over can_shrink goes through all of them a second time |
| 3 | 1183 | the whole primitive lists of the scene | PaintedFrame::record, gpui e66a0f5, crates/gpui/src/scene/painted_frame.rs:29, called at crates/gpui_renderer_wgpu/src/wgpu_renderer.rs:2121 | copies shadows, quads, sprites and the rest of the scene so that the next frame can be compared with it. In the pinned fork, so not ours to change here |
| 4 | 851 | children lists again | LoomHeaderPins.mayHoldHeader, Sources/LoomCore/PinnedHeader.swift:35, from Painter.showsPlainly, Painter.swift:524 | asks for every transparent element if one of its children is a header, by a hash lookup per child |
| 5 | 786 | the items of the frame before | Stage::replay, Devkit/gpui/src/desktop/stage/replay.rs:105 (626 own, 160 in the `any` before the loop) | reads the old items and writes them moved into the new frame, also when the move is zero |
| 6 | 662 | RowRecording of every row on the screen | Painter.replay, Devkit/desktop/Sources/LoomDesktop/RowReplay.swift:127 | checks pictures, notes and blocks of each row, then keeps each of them again |
| 7 | 380 | the table of rows | Painter.row, RowReplay.swift:68 | one hash lookup and one object per row |
| 8 | 351 and 185 of retain | elements that are not replayed | Painter.drawOnce, Painter.swift:704 | the ordinary walk |
| 9 | 348 | instance buffer of the renderer | write_instances_with_paths, gpui_renderer_wgpu/src/wgpu_renderer.rs:3229 | copies the primitives into the mapped buffer. In the pinned fork |
| 10 | 230 | the damage of the frame | FrameDamage::advance, crates/gpui/src/scene/damage.rs:214 | compares with the frame before. In the pinned fork |

Together about 9,200 of 19,122 lines. The rest is spread: malloc_consolidate 288, free 231, the driver about 1,130 in all. Not measured: whether taking one of them out shows on the clock.

## 1d, first half: which linker works today (read from the built file, bed25979)
rustc 1.100.0 links libloom_gpui.so with the lld it ships (.comment: "Linker: LLD 23.1.5"), so lld is there without any setting on Linux x86_64. .text of the plain library is 28.9 MB (0x1b91e37), .eh_frame 2.8 MB, .rodata 4.7 MB; size: 39,318,682 text for the plain one, 39,454,955 for the x86-64-v3 one.
