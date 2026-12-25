# KEY send: a painted frame can go to another thread, newest first

Branch `check-send-0` = 202c13e5 on the zoom candidate e45ad74f. Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image `swift:6.2.3-noble` (/usr copied to /opt/swift), Rust 1.100.0. Below "base" is e45ad74f and "send" is the last commit of `check-send-N`.

## In short (state of all points)

- check-send-3 (the answer to section 7) compiles, its tests pass, costs nothing measurable in instructions or peak memory, and all pictures are equal. Every point of section 7 is closed.
- Open before it is taken: large turned pictures have their pixels twice in memory, not measured (8d), and a picture stays until the next painting (8c).
- check-late-0 does what it promises: the 137 M step in the chat is gone, the start is 79 M dearer.
- Two SceneCarryTests fail on the zoom candidate e45ad74f itself on this machine (6).

## 8. The answer of the author: check-send-3 = 714606b8 (STATE 14:16 UTC, points a to e)

### a. Compiles without a fix
`cargo test --locked --lib --features capture`, all 875 listed tests in 4 processes: 862 passed, 0 failed, 13 ignored (`logs/rust-send3`). The Release library with thin LTO builds as well.

### b. The three tests on top, check-send-4 = e33426d6
painter.rs already has two of them in the new form (an image goes even if another thread lets go last; every thread that paints a bitmap gets its pixels). Added for glass, where nothing tested it: an effect goes after its last owner on another thread, and every painting thread gets the effect. Both pass (`logs/send4-tests.log`, 55 passed with their neighbours). What goes away goes at the next `painter::sweep`, not at once, so the tests sweep first. The old test about the thread that takes the pixels is gone.

### c. Read again as a strict maintainer (read, not measured)
Points of section 7: 1 closed (Weak plus sweep on the painting thread), 2 closed (pixels are copied, nothing is taken out), 3 closed as asked, the recording thread keeps no decoded effect, 4 closed (the block is in the frame, tested with a frame recorded on another thread), 5 closed (`Returned`, tested), 7 and 8 closed (Bitmap has one key, painter.rs has the thread's own copies).
Sound: the key of `Made` is an address, and the Weak beside it keeps that allocation, so no new Bitmap can get the address of an entry that is still there. `Returned` is locked only for one push or pop. `Arc::into_inner` instead of try_unwrap closes the race of two last owners. `specks` is not cleared in Drop any more, `begin` does it.
New, to weigh:
- A picture lives until the NEXT painting after its last owner. When a turned picture disappears and the window then rests, its copy (and the texture of the renderer, which waits for the same Rc) stays as long as nothing is painted. Before it went at once.
- Pixels exist twice in main memory as long as a picture is shown, also with a video as pattern, where each frame of the video is copied again.
- `Glass::new` decodes the whole program only to check it and to find its area, `painter::effect` decodes it again. Area and check could be read without building the images.
- A frame holds its text blocks. A block that Swift has freed lives on as long as the frame, the kept frame of the replay and the kept scene hold it.
- `Shape::Text` looks up and clones the block once per recorded line, also for lines that are not painted. Before it was once per run of lines with the same block, while painting.

### d. The price: none that can be measured in these scenes
`scripts/three.sh`. send3 = 714606b8, base = e45ad74f, same Swift program, thin LTO both. Main thread, M instructions per step, mean of 240 steps, three runs each, 2 at a time:

| scene | base | send3 | difference of the means | p99 base | p99 send3 |
|---|---|---|---|---|---|
| media-grid-zoom | 4.293, 4.293, 4.293 | 4.284, 4.278, 4.285 | -0.011 | 39.38 | 39.37 |
| chat-fling-live | 8.235, 8.237, 8.238 | 8.232, 8.230, 8.230 | -0.006 | 29.20 | 29.20 |
| sticker-grid-fling | 8.406, 8.406, 8.404 | 8.403, 8.404, 8.400 | -0.003 | 18.13 | 18.14 |

Peak memory (VmHWM), five runs in turns, MB, median [min to max]:

| scene | base | send3 | base again |
|---|---|---|---|
| media-grid-zoom | 336.4 [335.8 to 339.5] | 337.1 [336.1 to 338.0] | 336.2 [335.7 to 338.9] |
| chat-fling-live | 247.9 [246.0 to 248.7] | 248.0 [247.5 to 248.2] | 248.0 [247.6 to 248.4] |
| sticker-grid-fling | 254.1 [253.8 to 254.9] | 254.5 [254.2 to 255.1] | 254.2 [254.0 to 254.5] |

All inside the scatter of base against base. The 2 MB less that check-send-1 had in the chat are not there with check-send-3.
Pictures: 240 of 240 steps equal, byte for byte, in all seven scenes of section 4, base again and send3.
NOT measured: the doubled pixels of a LARGE turned picture. The pictures that turn in these scenes are small. From reading, `painter::image` clones the pixels, so a picture of N bytes costs N more as long as it is shown, up to the 33.5 MB the author names. No scene here shows that case, so this result does not clear it: a scene with a large turned layer is needed, or an image that shares the pixels (EffectContents takes a Vec today, and the gpui fork stays unchanged).
Complete suite of Devkit/desktop with the host library of 714606b8 (`scripts/suite3.sh`, the marked one): 3559 run, 2 skipped, the same 2 SceneCarryTests fail with the same 13 messages as on the base, nothing else.

### e. check-late-0 = 39928b99 beside main e1558cb1: as expected
Compiles without a fix. Its test a_new_window_prepares_paths_in_its_first_frames_and_shows_nothing_of_it passes (only this test was run on the branch, not the whole library). `scripts/late.sh`, chat-fling-live, two runs each, main thread, M instructions:

| | main | main again | late | late again |
|---|---|---|---|---|
| mean of 240 steps | 8.263 | 8.265 | 7.774 | 7.775 |
| mean without step 5 | 7.725 | 7.728 | 7.718 | 7.719 |
| median | 7.507 | 7.502 | 7.491 | 7.492 |
| p99 | 29.43 | 29.42 | 28.46 | 28.47 |
| max | 136.65 (step 5) | 136.68 (step 5) | 37.84 (step 1) | 37.83 (step 1) |
| first part (start to second tick mark) | 677.9 | 677.8 | 756.3 | 756.4 |
| first 30 parts | 719.1 | 719.0 | 798.5 | 798.5 |

Step 5 costs [21.1, 21.09] M in the two late runs. The start is 79 M dearer, step 5 is cheaper by more than that. The other steps are the same. Pictures: 240 of 240 steps equal, main again and late. The driver is lavapipe, so how dear the pipeline is on a real GPU is not known from this.
Also seen here: the same step of about 137 M is in step 5 of chat-fling-live on e45ad74f, check-send-1 and check-send-3.

## Summary of check-send-1 (all seven points done)

- 202c13e5 does not compile, one cause, fixed in check-send-1 = f93009ba.
- Rust tests 859 passed, 0 failed, 13 ignored. Suite 3559 run, 2 failed (SceneCarryTests), the same 13 messages with the library of the base: a matter of the zoom candidate, not of this commit.
- Cost of the main thread: at most 0.006 M per step more in seven scenes where runs can be compared, the limit is 0.05.
- Pictures equal in 240 of 240 steps of seven scenes. Peak memory not higher.
- As a change that alters nothing today it passes. Before a frame is really sent, four things have to be solved, see 7: two leaks (images, effects) when the last Arc is dropped on another thread, a picture whose pixels were read on one thread is lost for the other, and text blocks are looked up in the state of the recording thread.
- Not done: macOS and Windows are not compiled or measured. A tiled pattern was not seen in the scenes, only in the Rust tests. Times below are from a software renderer.

## 5. Peak memory, five runs of each side in turns

`scripts/after.sh`: `times.sh SCENE 5 base send base+` (runs base, send, base+ in turns, nothing else on the machine, cores 0-3), peakMegabytes of the report, median [min to max]:

| scene | base | send | base again |
|---|---|---|---|
| media-grid-zoom | 336.5 [334.1 to 339.3] | 335.2 [334.9 to 336.3] | 336.4 [336.4 to 336.8] |
| chat-fling-live | 247.5 [246.2 to 248.0] | 245.5 [244.8 to 245.8] | 247.6 [247.2 to 248.0] |

Zoom: inside the scatter. Chat: 2 MB less, no run of send reaches the lowest run of the base; why was not looked at.

## 4. Pictures: equal in every step of seven scenes

`scripts/pictures.sh` = `pair.sh SCENE - base base+ send`, all 240 steps, byte for byte. base+ (second run of the base) against base: 240 of 240 in every scene. send against base: 240 of 240 in every scene: media-grid-zoom, media-grid-fling, chat-fling-live, sticker-grid-fling, search-typing, chat-glass-chrome (glass on the screen), nested-cards (a turned picture in all 240 steps; also in chat-fling-live and chat-glass-chrome, see 3).
Different pictures among the 240: 240, 240, 236, 128, 240, 188, 240. media-grid-zoom moved the kept scene in 222 steps, 12 full because asked, 5 because the scene could not be moved, 1 idle, the same in all three runs, so the kept scene is covered. A tiled pattern (Shape::Pattern) was not found in the kept callgrind steps of these scenes, so count it as covered by the Rust tests only.

## 3c. media-grid-fling with less load: no extra cost

`JOBS=2 count.sh base:media-grid-fling:LOAD=1 send:media-grid-fling:LOAD=1 ...` (LOAD only names the run), 3 runs each. Base 6.364, 6.364, 6.365, send 6.360, 6.359, 6.360 M per step, p99 12.83 on both sides. Steps 64 to 72 cost the same on both sides in all six runs. So the photos arrive in the same steps when the machine is not full, and the +0.032 of 3b was the time of arrival under load, not the change.

## 3b. The two scenes with photos, base 6 runs, send 5 runs

`scripts/more.sh`, read with `scripts/scatter.py`, `scripts/window.py`, `scripts/who.py`. Mean of all 240 steps, M per step:

| scene | base (6 runs) | send (5 runs) | send - base, standard error | p99 base | p99 send | the steps in which no run repaints more than another |
|---|---|---|---|---|---|---|
| media-grid-fling | 6.727 [6.694 to 6.746] | 6.759 [6.675 to 6.791] | +0.032, 0.023 | 12.27 | 12.32 | 196 steps: 6.4437 to 6.4390, -0.005 |
| media-grid-zoom | 4.785 [4.373 to 5.362] | 4.582 [4.286 to 5.215] | -0.203, 0.231 | 39.36 | 39.37 | 167 steps: 4.4899 to 4.4961, +0.006 |

Under the limit of 0.05 in both, by all steps and by the steps that can be compared. The +0.032 of the fling comes from 2 steps: in steps 68 and 69 four of the five send runs repaint a row (about 7 M instead of 4.1 M), none of the six base runs does. The extra cost is in Swift code (painter 3.913 to 3.948), Window::draw and Scene::paint do not grow (0.743 to 0.739, 0.636 to 0.632). The likely reason is a photo that arrives one step earlier or later, but that is NOT proven: 4 of 5 against 0 of 6 is a lot for chance. Settled in 3c.

## 3. Main thread, M instructions per step, mean of all 240 steps

`scripts/counts.sh` (tools/count.sh, 4 at a time): base:SCENE, base:SCENE:AGAIN=1 (the second run of the same package), send:SCENE. base = e45ad74f, send = f93009ba, same Swift program, only libloom_gpui.so differs, both with thin LTO as in package.sh. (A first library without thin LTO was thrown away before any number was taken from it.)

| scene | base mean | base again | send mean | send - base | base p99 | again p99 | send p99 |
|---|---|---|---|---|---|---|---|
| chat-fling-live | 8.240 | 8.238 | 8.237 | -0.003 | 29.19 | 29.20 | 29.20 |
| sticker-grid-fling | 8.403 | 8.405 | 8.406 | +0.002 | 18.15 | 18.15 | 18.13 |
| search-typing | 9.959 | 9.959 | 9.956 | -0.004 | 45.51 | 45.51 | 45.49 |
| chat-glass-chrome | 4.890 | 4.890 | 4.889 | -0.001 | 16.33 | 16.34 | 16.35 |
| nested-cards | 8.443 | 8.444 | 8.448 | +0.004 | 23.47 | 23.46 | 23.53 |
| media-grid-zoom | 5.362 | 5.117 | 5.215 | -0.147 | 39.35 | 39.37 | 39.37 |
| media-grid-fling | 6.730 | 6.735 | 6.788 | +0.059 | 12.65 | 12.28 | 12.89 |

The first five are far under the limit of 0.05. The two scenes with photos cannot be judged from one run: photos arrive at another frame in every run, single steps differ by up to 11 M between two runs of the base. The median of the differences step by step is -0.002 (zoom) and -0.006 (fling). More runs: 3b.
A turned picture is painted by the base in 224 steps of chat-fling-live, 120 of chat-glass-chrome and 240 of nested-cards (Turned::paint in callgrind; in send this function is inlined and has no symbol).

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
