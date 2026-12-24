Read VERIFY.md on this branch and follow it: check a finished branch of this fork, don't change it. Push results to verify-KEY early and often.

KEY: weather3d
COMMIT: ce1232341e97afa443e7cfba5bde127db2a69bde (branch desktop-weather3d)
BASE: 2ef072e4
WHAT: weather particles of Scene3D (rain, snow, fireflies, glyphs) are drawn in LoomDesktop from code shared with the Metal renderer. Never compiled: report compile errors first, for every target. Expected places: RasterLane3D.swift, SceneRaster3D.swift (addCards), ParticleGlyph3D.swift, SceneParticles3DTests.swift.
FIRST: root, --filter 'ParticleFlight3DTests|SceneParticles3DTests' (20 new tests), then Loom3DPortableTests complete; Devkit/desktop, --filter 'SceneParticleTests|SceneAsciiTests|SceneGlyphsTests|SceneTests|ScenePhysicsTests'.
SUITES: root and Devkit/desktop, complete.
If an expected value in a new test fails, report the numbers, don't adjust the test.
PICTURES: Release, --shot, --size 480,320 --scale 2, documents in weather3d/ on this branch. Before and after: rain, snow, rain-ascii. Must be identical pixel for pixel before and after: rain-none, snow-none, rain-ascii-none. Only after: close (glyphs upright, not mirrored, partly hidden by the box), rain-live with --wait 0.5 and --wait 1 (splashes, the rain has moved).
COST: Release, 960 x 640, rain-none without paused: true on BASE and COMMIT, then rain-live on COMMIT.
