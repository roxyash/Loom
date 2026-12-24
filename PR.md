# LoomDesktop: draw `Panel3D(.texture)` in `Scene3D` on Linux and Windows

## Key change

The views of a texture panel stand in the scene in LoomDesktop and take taps there.

- LoomDesktop's own painter draws the views of a panel, and the host rasters them into a picture without a window (`stage/soft/panel.rs`, `ScenePanels.swift`). The picture is made again only when what it shows changes.
- `PanelRaster3D.swift` puts the picture on its quad or on a bevelled face, after the meshes and sample by sample, with depth, light, fog and shadows. The shared renderer files only get the hook for it.
- Size, memory limit, bevel and occlusion rules move from `Panels.swift` to `Portable/PanelTexture3D.swift`, and LoomUI uses them from there.
- Pointer input goes through the projection of the panel (`PanelProjection3D.swift`).

## Reason

The CPU renderer skipped panels, so a sign, a screen or a cube of six panels was missing on Linux and Windows.

## Screenshot/video result

Headless LoomDesktop, `panels.loom`. `before.png` is main at 26758bda, `after.png` is this change, `after-taps.png` is this change after a click on the toggle and one on the slider.

## Testing

Tested commit: 603af37b2deaa9a9a7c42eee546dcf4eaa523b5e, on main 26758bda. Linux, Swift 6.2.4, debug build.

- `swift test` in the root: 7061 tests, 2 skipped, 0 failures (main: 7049 tests, 2 skipped, 0 failures)
- `swift test` in `Devkit/desktop`: 1939 tests, 0 failures (main: 1927 tests, 0 failures)
- `cargo test --release --locked --features capture` in `Devkit/gpui`: 493 passed, 5 ignored, 0 failed (main: 490 passed, 5 ignored, 0 failed)
- New tests: 12 in `Loom3DPortableTests`, 12 in `LoomDesktopTests`, 3 in `Devkit/gpui`.
- `scripts/unsafe-diff.sh` prints nothing.

Not tested:

- macOS. `Sources/Loom3D/Panels.swift` changed and was not compiled, because the change was made on Linux. `Loom3DTests` needs a run there.
- Windows, and a real window or GPU.
- Speed was not measured. While a scene with panels is on screen, every frame walks the views of its panels to see if they changed.
- A document with panels does not reuse list rows from the last frame, because the painter turns that off when it is given body placements.

Known differences to LoomUI:

- `Panel3D(.layers)` is still not drawn.
- Views in a panel animate to their end. LoomUI stops redrawing after 0.45 s.
- Of two panels under the pointer the nearest one gets it, and its solid parts cover the one behind. LoomUI goes by document order.
- Glass, blurred backdrops and wallpaper patterns are left out of a panel, and a view with a blend mode is drawn without it.
- A focus ring, a caret menu and a tooltip are drawn over the window, not in the scene.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no new element kinds.
- [ ] Compiled and tested on macOS and Windows.
