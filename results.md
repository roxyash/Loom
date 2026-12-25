# KEY system, results (newest first)

Machine: Ubuntu 24.04 x86_64, 4 cores, Swift from the Docker image `swift:6.2.3-noble`, Rust 1.100.0. "system-0" is 369655e8 (`check-system-0`), "base" is 714606b8 (`check-send-3`).

## 3a. X11, the list by hand: equal in all 12 pictures
`hand.sh sys off` and `hand.sh sys on --render-thread` (library of f43eb1fd = 369655e8 plus a test and the time limit of point 5, program of 369655e8; an earlier state of this file said 369655e8, that was wrong: two builds shared a target folder and the later library was copied, Xvfb without a window manager, software driver, document tools/hand.loom), pictures of the whole screen, compared pixel by pixel after each step: start, click on a button, wheel, five new sizes during a wheel scroll, right click with a menu drawn by the document, menu closed, window unmapped, mapped again, covered by another window, uncovered, second window opened, first window closed right after a wheel burst. 0 different pixels in all 12. The click counts up and the wheel scrolls, so the child does not take them. The child has the size of its parent after the five sizes. Closing: 82 ms with the thread, 33 ms without, one run each. What is on the screen DURING the change of size was not looked at.

## 2b. macOS: compiles, types only
`scripts/mac.sh` = `cargo check --locked --lib --target aarch64-apple-darwin` with `--features desktop` and with `--tests --features capture`: 0 errors, no Apple SDK needed. The thread has no step for the Mac, so only the shared part is checked.

## 2. Windows: compiles as it is, types only
`scripts/win.sh TREE NAME ARGS`: `cargo check --locked --lib --target x86_64-pc-windows-msvc`, RC = llvm-rc-18, CC = clang-cl-18 (Ubuntu packages), no SDK, debug, placeholder shaders. The four runs, 714606b8 and system-0, each with `--features desktop` and with `--tests --features capture`: 0 errors in all four, the same 15 warnings in all four, none in apart. system/windows.rs is in the dependency list of the checked crate. Nothing was linked or run on Windows: the two tests in windows.rs and the behaviour of the child window are only read.

## 1b. Linux: tests pass, no fix needed
- `testbin` of 1a over 3 processes (`scripts/shards.sh`): 896 listed, 882 passed, 0 failed, 14 ignored.
- The ignored X11 test, `GPUI_TEST_ISOLATED_DISPLAY=$DISPLAY testbin --ignored apart::system` with a private Xvfb: 3 of 3 runs pass.
- Lock file of Devkit/desktop/Tests/lifecycle: `cargo metadata --locked` accepts it.

## 1c. The three ignored tests of 645efefa
| 645efefa | says the same in 714606b8 |
|---|---|
| an_image_goes_when_the_last_owner_is_on_another_thread | painter::an_image_goes_even_if_another_thread_lets_go_last |
| a_picture_that_one_thread_has_read_can_be_painted_on_another | painter::every_thread_that_paints_a_bitmap_gets_its_pixels |
| an_effect_goes_when_the_last_owner_is_on_another_thread | none for an effect, so brought over: glass::an_effect_goes_even_if_another_thread_lets_go_last, 3443659d on `check-system-1` |

All three pass. The two that say "goes" fail when `Made::sweep` does nothing (tried by hand), so they do show the leak. The entry goes with the next sweep of the painter, not at once.

## 1a. The Rust library compiles on Linux
system-0 compiles as it is, no fix: `cargo test --locked --lib --features capture --no-run` in Devkit/gpui. The lock file of Devkit/gpui is right (--locked).
