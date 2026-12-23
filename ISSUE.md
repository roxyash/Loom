# LoomDesktop: run physics and `g3d` functions in `Scene3D` on Linux and Windows

## What is missing

`Scene3D` is drawn on Linux and Windows since #2647, but `.body3d` and `.joint3d` are ignored and `g3d.*` calls do nothing. #2681 did the same work for 2D `Physics` containers. The 3D solver already builds on every platform. Only the code that connects it to a document lived with the macOS plugin.

```swift
import g3d
Scene3D(camera: .perspective(position: [0, 4, 8])) {
    Mesh(.plane).size([20, 1, 20]).body3d(.static)
    Mesh(.box).position([0, 3, 0]).body3d(.dynamic, drag: true).id("box")
}.frame(height: 300)
Button("Jump") { g3d.push("box", 0, 6, 0) }
```

On macOS the box falls, lands and can be thrown. In LoomDesktop on Linux it hangs in the air and the button does nothing.

## Scope

Works after the change:

- `.body3d` with rigid and soft bodies, characters, vehicles, sensors, breakable bodies and terrain, `.joint3d`, `gravity`, `fields`, `timeScale`, `tickHz`, `layers`, `seed`, `tickBudget`
- all `g3d` actions and queries, with the same limits per trust level
- `on collide3d`, `sensor3d`, `settle3d`, `arrive3d`, `budget3d`, the `physics...3d` events, `on fixedTick` and `on animationEvent`
- dragging a body that has `drag: true`
- the follow camera's dead zone, look ahead, bounds and shake, and `g3d.setCamera`

Left out:

- `g3d.keys()` is empty, because the host reports no key releases
- particles, emitters, glyph materials and `Panel3D` are still not drawn
- LoomDesktop on macOS has no `Scene3D` yet

## Acceptance criteria

- One copy of the rules: LoomUI on macOS and LoomDesktop use the same portable code.
- A paused world and a world at rest ask for no frames. A document without bodies and without `on fixedTick` creates no world.
- A scene that draws slowly (down to 10 frames a second) simulates at the same speed as one at 60.
- The tests run without a window and with a fixed clock.

## How to verify

`swift test --filter ScenePhysicsDriver3DTests` in the root, `swift test --filter ScenePhysicsTests` in `Devkit/desktop`, and

```sh
LoomDesktop Tests/Fixtures/demos/games/pebblemill.loom
```

Press space: the pebble knocks the crates off the ledge while the mill turns.
