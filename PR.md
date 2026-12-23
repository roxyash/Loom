# LoomDesktop: draw Particles3D and Emitter3D on Linux and Windows

## Key change

The CPU renderer of `Scene3D` draws both kinds of particles. `ParticleFlight3D` and `EmitterQuad3D` are the Metal vertex functions in Swift: same hash, same motion in closed form, same streaks, landings, bounces and splashes. `RasterSprites3D` tests them against the depth of the scene and blends them into the four samples of a pixel.

- `ParticleRanks3D` (which systems are drawn and how the budget is shared) and `ScenePhases3D` (how a gust eases in) moved out of the Metal files. The macOS renderer calls them, so there is one copy.
- The glyphs of `Particles3D` come from the monospaced font of the platform, laid out like the atlas of the Metal renderer. `Emitter3D` takes bitmaps from `--media` or `--icons`, in app documents only.
- `Scene3D(gust:)` now works in LoomDesktop. Swaying nodes follow it too.
- Limits are the ones of macOS. In addition a frame stops adding particles when their bounding boxes cover 32 times its area (at least 32 Mpx), so a document cannot stall the CPU with screen-sized particles.
- A paused scene, and one whose last particle is gone, asks for no frames. A scene without particles creates none of the new objects.
- `RasterLane3D.swift` and `SceneRaster3D.swift` get a few lines each, the rest is in new files.

## Reason

LoomDesktop drew `Scene3D` without rain, snow, sparks and confetti, so a document looked different on Linux and Windows than on macOS.

## Screenshot/video result

Headless LoomDesktop on Linux, 480 x 320 points at scale 2, after 0.5 s. The documents are next to the pictures.

| Document | Before | After |
|---|---|---|
| `weather.Rain` with collisions | `pictures/weather-before.png` | `pictures/weather-after.png` |
| `Emitter3D`, additive | `pictures/sparks-before.png` | `pictures/sparks-after.png` |
| `weather.Snow` and `weather.Fireflies` | `pictures/snow-before.png` | `pictures/snow-after.png` |

## Testing

Linux, Swift 6.2.3, branch at db888432 on main 3f61a488. Main was run at 94498f6a, 27 commits earlier, so its totals differ by more than the new tests.

| Suite | Branch | Main at 94498f6a |
|---|---|---|
| `swift test`, root | 7129 run, 2 skipped, 0 failures | 7077 run, 2 skipped, 0 failures |
| `swift test`, `Devkit/desktop` | 1927 run, 0 failures | 1893 run, 0 failures |

29 new tests: 7 compare places, sizes, colors, life times, drag, wander, wind, wrap, streaks, landings, bounces, splashes and emitter quads with the formulas of the shaders written out separately in the test. 18 check drawing, depth, light, fog, blending, sheets, clock, pause, limits and release of buffers. 4 run in LoomDesktop with the real font and a real picture.

`scripts/unsafe-diff.sh` is clean.

CPU time of a frame of 960 x 640 pixels, release build, 4 cores, measured before the rebase onto #2716: 12.8 ms for the scene with a spinning sphere, 16.2 ms with 6300 raindrops added. The sphere with sparks: 10.8 ms without and 13.6 ms with them.

## What was not tested

- The macOS build. `Renderer3D.swift` and `ScenePlugin.swift` were edited on Linux and not compiled. `Loom3DTests` (`RenderLimitsTests`, `ClockWrapTests`, `Particles3DTests`) cover the moved code there.
- A picture next to one from Metal. The comparison is with the shader formulas, not with pixels.
- Windows. The code is shared with Linux; the font there is Consolas.
- A window on a real display, and `cargo test` in `Devkit/gpui` (not touched).

Left out: grass, contact shade, footstep dust, rain rings on `.water`, SVG icons as emitter pictures. Linear light applies to the emitters, not to the surfaces under them.

## Confirmation

- No unsafe code, no comments, no new dependencies, no new syntax or element kinds.
- Caches are bounded: at most 158 glyphs and 16 pictures a scene, given back when the scene is hidden or removed.
- Docs: `Devkit/desktop/README.md`, `docs/loom3d.md`, `emitters3d.md` and `glyphs3d.md`, each under 30,000 bytes except the LoomDesktop README, which was over it before.
