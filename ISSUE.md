# LoomDesktop does not draw Particles3D and Emitter3D on Linux and Windows

`Scene3D` runs in LoomDesktop since #2647, but its CPU renderer skips both kinds of particles. A document with weather or sparks shows the same scene without them:

```loom
import weather from "loom:weather"
Scene3D(camera: .perspective(fov: 45, position: [0, 3, 8], target: [0, 1, 0]), background: "#1b2333") {
    Light(.ambient, intensity: 0.5)
    Mesh(.plane).size([60, 1, 60]).color("#3d4a5c")
    weather.Rain(intensity: 0.7)
    Emitter3D(image: "spark.png", rate: 40, life: [2, 3], direction: "random", size: [0.05, 0.12], blend: "additive")
}.frame(width: 480, height: 320)
```

The specs, the emitter simulation and the height field for collisions are portable already. The placing of `Particles3D` and all drawing exist only as Metal shaders.

## Scope

- `Particles3D`: placing, wander, drag, wind, gust, wrap around the camera, streaks, spin, collisions, bounce, splashes, `farFade`, light and fog.
- `Emitter3D`: alpha and additive blending, tint, intensity and curves, picture sheets, `stretch`, `facing`, `warmUp`, and blending in linear light in `linear` scenes.
- The limits per trust level of macOS, and no frames when no particle can move.

Not in scope: grass, contact shade, footstep dust, `.ascii`, glyph materials with rain rings on water, SVG icons as emitter pictures.

## Acceptance criteria

- For the same seed and time a particle has the position, size, color and age that the Metal vertex functions give.
- Particles are hidden by nearer objects and cover farther ones.
- At most 3000, 8000 or 20000 particles in at most 48 systems, and 1000, 4000 or 8000 emitter particles, are drawn (untrusted, user, app).
- A paused scene, and one whose last particle is gone, asks for no frames.
- A scene without particles creates none of the new objects.
- The macOS renderer gives the same picture as before.

## How to verify

`swift test --filter 'ParticleFlight3DTests|SceneSprites3DTests'` in the root and `swift test --filter SceneParticleTests` in `Devkit/desktop`. For a picture: `LoomDesktop pictures/weather.loom --size 480x320 --scale 2 --wait 0.5 --shot weather.png`, and the same with `pictures/sparks.loom --media pictures/media.json`.
