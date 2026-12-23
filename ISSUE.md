# LoomDesktop: confetti and `.letters()` in a `Physics` container on Linux and Windows

LoomDesktop simulates rigid bodies and joints since #2681, but `p2d.burst`, `p2d.confetti` and `.letters()` do nothing there. On macOS both work.

```
import p2d
state premium = false
Physics {
    Text("Loom Premium").letters().id("title").onTap { p2d.jump("title") }
    Button("Subscribe") { premium = true; p2d.burst(196, 330, 160) }
}
```

On Linux and Windows a tap on the button only changes the state, and a tap on the title does nothing.

## Scope

- `p2d.burst` and `p2d.confetti` with the arguments, colors, limits and motion of LoomUI.
- `.letters()` with `p2d.jump`, `push`, `velocity`, `spin` and `toss`.
- One copy of the rules: they move to the portable part of Loom2D and `LoomPhysicsPlugin` keeps using them.
- No new syntax, no change on macOS.

Left out: soft bodies, fluids, ropes, cloth, grains, tilemaps, sprites and cameras.

## Acceptance criteria

- At most 300 / 2000 / 6000 live pieces in untrusted / user / app documents.
- Pieces are painted over the container and its children and cut at its edges.
- A letter is a grapheme cluster as shaped. Wrapping, right-to-left text, ligatures and the ellipsis keep their places.
- When the last piece is gone or the letters are back, `on settle()` runs and no frame is asked for, and the plain text is painted exactly as before.
- Text with underline, strikethrough or spoilers doesn't split. A new text, color or place ends the letters at once.
- A document without them holds no pieces and no letters.

## How to verify

```
LoomDesktop party.loom --size 392x480 --scale 2 --tap title --tap mixed --tap buy --wait 0.03 (13 times) --shot after.png
```
