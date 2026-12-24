# LoomDesktop: keep blurred and shaded layers premultiplied up to the screen

## Key change

A blurred, bent, revealed or shaded view and a content shadow become a picture with `BgraImage::keep_premultiplied`, as decoded pictures already do, instead of `from_premultiplied_bgra`.

## Reason

These layers are drawn with premultiplied colors. They were divided by their alpha when the picture was made and multiplied by it again when GPUI uploaded it. A view whose blur changes, like the avatar in profile-parallax, paid for both on every scroll step.

## Screenshot/video result

Nothing visible changes. 15 documents were drawn by day and by night before and after, one of them a sheet with 24 blurred, shadowed and turned views and shader effects, and the PNG files are identical. A window with moving voice blobs doesn't repeat from run to run even on main, so it was compared without the blobs.

## Testing

Machine: Intel Xeon 2.60 GHz (4 virtual cores), Ubuntu 24.04, release build. Measured on 0877eafc, then rebased. Instructions: Callgrind, main thread, `LoomDesktop --bench profile-parallax --frames 80`. For this the bench was built without its idle frames after the scene, and the Swift side of both runs was that of 39f4beaf. Neither is part of the commit.

| What, profile-parallax | Before | After | Saved |
| --- | --- | --- | --- |
| Blurring a changed view and uploading it (23 times) | 442.0 M | 316.5 M | 28 % |
| Everything in the window loop on the main thread | 1,487 M | 1,360 M | 8.5 % |

`a_layer_reaches_the_screen_with_the_pixels_of_a_straight_picture` compares both ways for every pair of a color value and an alpha. Three existing tests read the raw bytes of a layer and now expect premultiplied numbers.

`cargo test --release --locked --features capture` in `Devkit/gpui` on 6f5daa67: 507 passed, 0 failed, 5 ignored. Main: 506 passed, 0 failed, 5 ignored.

Time: five ABBA blocks on one core, on an earlier version of this change and an earlier main, showed 4 % less for making the blurred picture. The upload, where most of the saving is, was not timed. In whole scenes two identical builds differed by up to 38 % per block, so no frame time is claimed. Not measured: macOS, Windows, energy, memory.

## Confirmation

No unsafe code (`scripts/unsafe-diff.sh` is clean), no comments, no API change, no new dependencies, no bench or fixture edits.
