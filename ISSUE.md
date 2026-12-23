# LoomDesktop: texture panels in `Scene3D` on Linux and Windows

LoomDesktop draws `Scene3D` on the CPU since #2647, but skips every `Panel3D`. On macOS the views of a panel stand in the scene.

```
state lit = true
Scene3D(camera: .perspective(position: [0, 2, 6])) {
    Mesh(.plane).size([20, 1, 20]).color("#8fb996")
    Panel3D(.texture, width: 2.6) {
        HStack { Text("Lamp"); Toggle(isOn: $lit) }.padding(20).background("#ffffff").cornerRadius(22)
    }.position([0, 1.2, 0]).rotation([0, -18, 0])
}.frame(width: 760, height: 480)
```

On Linux and Windows the scene shows only the ground, and the toggle can't be used.

## Scope

- `Panel3D(.texture)` in the first scene of a document: depth, light, fog, cast and received shadows, tint, `.material(.unlit)`, `bevel`, `shade`.
- The memory limits of LoomUI: 8, 32 or 64 MB for untrusted, user and app documents.
- Taps, hover, scrolling and drags through the projection, `.hoverable(false)`.
- The rules that don't need Metal move to the portable part of Loom3D, and LoomUI keeps using them.
- No new syntax, no change on macOS.

Left out: `Panel3D(.layers)`.

## Acceptance criteria

- A mesh hides a panel behind it and a panel hides a mesh behind it. A clear part of a panel shows what is behind, a half clear part mixes with it.
- Six panels with `bevel` at `width / 2` from a centre close a rounded cube without gaps.
- A panel is drawn again only when what it shows changes. At rest it asks for no frames.
- A tap reaches the view that is drawn under the pointer. A panel whose centre is hidden by a mesh takes no taps, as on macOS.
- A hidden scene gives back the pictures of its panels.
- A document without panels holds none, and its scenes skip the panel pass.

## How to verify

```
LoomDesktop panels.loom --size 760x480 --scale 2 --shot after.png
LoomDesktop panels.loom --size 760x480 --scale 2 --click 580,222 --click 545,243 --wait 0.6 --shot after-taps.png
```

The first picture shows a cube of six panels and a card with a toggle and a slider behind a post. In the second one the toggle is off and the slider has moved.
