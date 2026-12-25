# all: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift), Rust 1.100.0.

## State 17:46 UTC
Both branches are joined and pushed: `check-all-0` 2928a67f, `check-all-1` 991f3a6c. The Release package of main 5985f907 is built (2863 s beside the others). Building: Release package of check-all-0 (Rust done, Swift since about 17:35) and the Swift tests of check-all-0 (debug, since 17:46).

## 3. Rust library tests, `cargo test --lib --features capture`, 4 processes (scripts/shards.sh)
| | listed | passed | failed | ignored |
|---|---|---|---|---|
| check-all-0 2928a67f | 956 | 938 | 0 | 18 |
| check-all-1 a33b0c85 | 980 | 960 | 2 | 18 |

The two of check-all-1, both pass on 991f3a6c (run alone): apart::host every_method_of_every_system_is_handed_on asks cargo for its metadata offline and needs `cargo fetch` first, no fault of the code; a_step_is_sent_to_the_painter_with_the_turn_of_its_time was my new test, it went back in time in one window and so had two timers for each step. 991f3a6c differs from a33b0c85 only in that test.
**A fault of the plain merge, fixed in check-all-1**: with the thread on a spinner would have stood still, main (a166c34e) turns it without a new scene and the painter never heard of it. Without the fix the new test fails at step 1. check-mix-2 has no such spinner under it (bed25979), so it is not touched.

## 2. check-all-1 = check-all-0 + check-thread-2 = 991f3a6c (joined by hand, type checks)
Merge of 6f0a8442. In conflict: stage.rs, stage/carry.rs, stage/soft.rs, stage/soft/sprite.rs, surface.rs, window.rs.
| place | kept | why |
|---|---|---|
| stage.rs, Outline | main, with Arc and OnceLock | main keeps the steps of a path and builds the gpui path only when it is drawn (Contours, Rc and OnceCell). A scene has to cross threads, so Rc became Arc and OnceCell became OnceLock. With the thread on the path is therefore built on the painter |
| stage.rs, Scene | both | main's `time` (spinner colours) and the thread's `home` (where the buffers go back to) |
| stage.rs, eq, drop, begin, end | both | Arc::ptr_eq and into_inner of the thread, items_alike and Frame::clear of main (the thread cleared only items and stops, main also has colors and cycles) |
| stage.rs, paint | main's split in paint and paint_items, with painter::sweep and media::sweep_enlarged in paint only | paint_items also draws the still parts beside a spinner, there nothing may be swept |
| stage.rs, text | the thread | a text carries its block, `last_text` is gone |
| stage/carry.rs, carry/shapes.rs | the zoom, with Arc, `home`, `time` and the block | as in check-mix-2, plus `time` |
| soft.rs, sprite.rs | main's `zooms` and signature, the thread's Bitmap and block | |
| surface.rs, window.rs imports | main's list plus painter, apart | pinch moved in main |
| window.rs, paint | main's stills of a spinner, else apart::paint | |
| window.rs, turn_scene (no conflict shown) | new: a frame that only turns a spinner is sent to the painter when there is one | without it main would draw it into its own scene, which nobody shows while the thread paints. Test: a_step_is_sent_to_the_painter_with_the_turn_of_its_time |
Read, no change needed: the table of opaque pictures (boxes) is one per thread, the painter fills its own; is_under runs where the scene is painted.

## 1. check-all-0 = check-base-2 3486d6c4 + search + boxes = 2928a67f
| commit | from | conflict |
|---|---|---|
| a206d61a search | 4bdce13a and f5e11a70 folded into one | Painter.swift, one place: at the start of a frame the zoom branch opens the kept scene (carry.begin, interrupt, join) right after the lines that the search replaces. Both kept: isMoving, leavesLast and the new skipsContainers come first, then the kept scene opens. A kept scene is not opened while a transition runs (carries asks transitions.isEmpty), so the search and the zoom do not work in the same frame (read, not tested) |
| 2928a67f boxes | check-ready-boxes 33071011, its three commits folded into one | none |
