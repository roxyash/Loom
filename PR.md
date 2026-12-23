# LoomDesktop: run physics and `g3d` functions of `Scene3D` on Linux and Windows

## Key change

- `.body3d`, `.joint3d`, `on fixedTick`, the 3D physics events and all `g3d` functions work in LoomDesktop on Linux and Windows. A body with `drag: true` can be dragged and thrown.
- The rules that connect a world to a document moved from `LoomScenePlugin` to `SceneSimulation3D` in `Sources/Loom3D/Portable`: gravity and fields, events, the fixed tick and its budget, the follow camera, `g3d` queries and actions. `Custom3D.swift` and `Game3D.swift` moved there too. LoomUI on macOS runs the same class.
- `SceneDriver3D` runs it for LoomDesktop. A paused world and a world at rest ask for no frames. A scene without bodies and without `on fixedTick` has no world.
- A frame longer than 1/30 s is split for the physics step in LoomDesktop, so a scene that draws 10 times a second falls as fast as one that draws 60 times.
- `on animationEvent` runs in LoomDesktop as well.

Two small changes on macOS come with the shared code. A sleeping world wakes when the document changes `gravity`, it used to stay asleep until something else woke it. A scene with `fields` and no bodies no longer keeps its frame clock running for a world that does not exist.

Left out: `g3d.keys()` is empty because the host reports no key releases. Particles, emitters, glyph materials and `Panel3D` are still not drawn.

## Reason

`Scene3D` is drawn on Linux and Windows since #2647, but bodies stayed in the air and `g3d` calls did nothing. #2681 did the same for 2D.

## Screenshot/video result

`Tests/Fixtures/demos/games/pebblemill.loom` in LoomDesktop on Linux without a window, after a press of space. The pictures were taken on 94498f6.

Before: the pebble stays where it was thrown and the mill stands still.

![before](before.png)

After, at the hit and about a second of scene time later:

![hit](after-hit.png)
![after](after.png)

## Testing

Linux, Ubuntu 24.04, Swift 6.2.3, debug build. The branch is on main d9440a8 and was tested there. Main itself was tested at 94498f6, as was the branch at that point.

| Tests | main 94498f6 | branch on 94498f6 | branch on d9440a8 |
|---|---|---|---|
| root package | 7077 run, 2 skipped | 7098 run, 2 skipped | 7110 run, 2 skipped |
| `Devkit/desktop` | 1893 pass | 1903 pass | 1912 pass |

No failures in these runs. Main at d9440a8 was not run on its own. `Devkit/gpui` is not touched, so its tests were not run.

- New: 21 tests in `ScenePhysicsDriver3DTests` and 10 in `ScenePhysicsTests`, without a window and with a fixed clock.
- With `allowsPhysics = false` as on main, 14 of the 21 fail. Breaking the step split, the fixed tick's layout, the pause check, the wake on a gravity change and the animation events fails the five tests that cover them.
- `scripts/unsafe-diff.sh` reports nothing.

Not tested:

- macOS. `ScenePlugin.swift` was only type-checked on Linux against stand-ins for LoomUI and Metal. `Loom3DTests` need a run on a Mac.
- Windows.
- A real window with a pointer, and a Release build.

## Confirmation

- [x] No unsafe code, no comments, no new dependencies, no new element kinds
- [x] No changes to benches and fixtures
- [x] The docs say what works on which platform
