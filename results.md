# KEY send: a painted frame can go to another thread, newest first

Branch `check-send-0` = 202c13e5 on the zoom candidate e45ad74f. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0. Below "base" is e45ad74f and "send" is the last commit of `check-send-N`.

## 6. Complete suite of Devkit/desktop, f93009ba: 3559 run, 2 skipped, 2 failed, both fail on the base too

`scripts/suite.sh ~/r/tree-test/Devkit/desktop desk 3`, every listed test, three processes side by side, a Release build beside them. Swift Package without PlatformServices, as in verify-cheap. The Swift tests do not differ from e45ad74f, only the host library does (unmarked Release library of f93009ba).

Failing: SceneCarryTests.testABarThatFadesDuringAZoomLooksLikeAPaintedOne (7 assertions) and testAWheelDuringAZoomMovesTheKeptScene (6 assertions), all at SceneCarryTests.swift:121: fewer frames are moved than the test wants, for example 1 instead of at least 107 at step 116. SceneCarryTests alone (16 tests), twice with the library of f93009ba and twice with the library of e45ad74f (plus the marks) under the same test program: the same 13 messages in all four runs, word for word (`logs/carry-plain-*.log`, `logs/carry-base-*.log`). So this change does not cause them. They belong to the zoom candidate and were not looked into here. The other 14 carry tests pass.

## 7a. Tests that show the leaks and the lost picture, check-send-2 = 645efefa

Tests only, marked ignored because they fail by design: `cargo test --locked --lib --features capture -- --ignored another_thread thread_has_read`. 3 run, 3 failed (`logs/leak.log`):
- an_effect_goes_when_the_last_owner_is_on_another_thread: 1 effect left, 0 expected.
- an_image_goes_when_the_last_owner_is_on_another_thread: 1 image left, 0 expected.
- a_picture_that_one_thread_has_read_can_be_painted_on_another: the second thread gets None.
No thread is started in the program yet, so none of this happens today. It has to be solved before a frame is sent.

## 7. Read as a strict maintainer (read, not measured; points 1 and 2 are also shown by tests, see 7a)

1. Leak across threads. `EFFECTS` (glass.rs) and `IMAGES` (picture.rs) belong to one thread, and `Drop for Program` / `Drop for Source` remove the entry only from the map of the thread that drops the LAST Arc. As long as no thread is started this is the painting thread and all is well. With a second thread the caches of the main thread (`Sprites`, `layers.turned`, `lenses`, `PROGRAMS`, the texture of a video) will often be the last owner, so the image with its pixels stays in the map of the painting thread until that thread ends, and the renderer keeps its texture too, because it only holds a Weak to that image.
2. Lost picture. `Picture::image()` TAKES the pixels. The first thread that asks has them, every other one gets None and draws nothing, without a message. The main thread asks too: `soft.rs` (a turned picture inside a group) and `blend/soft.rs` (a tiled pattern under a software blend). A sprite or a held turned picture that was read there once can never be painted by a second thread. The test `a_picture_is_painted_on_the_thread_that_takes_its_pixels` fixes this as intended behaviour.
3. An effect of glass is always decoded and kept on the thread that records it (`Glass::new`), also when another thread paints it: it then exists twice, and the copy on the painting thread is the one that leaks (point 1).
4. Send is not enough for text. `Shape::Text` holds only the number of a block, and painting looks it up with `text::block(id)` in the thread-local STATE. On another thread every text would be missing. So `crosses_threads::<Frame>()` promises more than a Frame can do today; the check of `text::Block` next to it is the hint, but nothing in the frame carries the blocks.
5. Buffers. `Drop for Scene` gives the vectors to the STAGE of the thread that drops it. On a painting thread this creates a second Stage, keeps up to its spare buffers there, and the main thread allocates new ones. In `end()` and `Carry::buffer` a frame that the other thread still holds is simply not reused, that is correct (`into_inner` after `strong_count` is safe, the worst case is one more buffer).
6. Deadlock: none found. The only lock is the Mutex of `Source`, held for one `take`, nothing is called under it. `RefCell`: no Picture or Glass is dropped while IMAGES or EFFECTS is borrowed, the removed value leaves the closure and is dropped after the borrow. Thread end is covered by `try_with`.
7. Not needed for sending: two numbers for one picture. Each `Picture` has an id of its own, and Sprite, Texture (media/pattern.rs), `layers.turned` and so Turned and Pattern keep another `next_id()` made in the same line. `Picture` could hand out its id and the four others go away.
8. Names. `Picture` exists already in shader_texture.rs with another meaning, and `Part::Picture` is a photo. `next_id` lives in turn.rs and numbers glass programs now. `Glass::effect` looks like a getter and may decode; `Picture::image` looks like a getter and moves the pixels out.

## 1b. Rust library tests, f93009ba

The test binary of `cargo test --locked --lib --features capture`, debug, all 872 listed tests spread over 4 processes (`scripts/shards.sh`): 859 passed, 0 failed, 13 ignored (marked so in the source). The carry tests of the Rust side are among them. The two new tests of `picture.rs` pass.

## 1. Compile

202c13e5 does not compile, 2 errors, one cause: `blend/soft.rs` still read the fields of EffectImage (`contents`, `texture`) from the picture of a tiled pattern, which is a `Picture` now. Fixed in `check-send-1` = f93009ba (3 lines, the image comes from `Picture::image()`). With it `cargo test --locked --lib --features capture --no-run` in Devkit/gpui builds. Both compile-time checks (Frame and text::Block are Send and Sync) hold.
