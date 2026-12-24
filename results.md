# game3d: a2d7aae against 2ef072e4

Linux, Ubuntu 24.04, Swift 6.2.3 from the official Docker image, debug tests, 4 cores.

## Compile

- Root package with all test targets: no errors.
- Devkit/desktop with all test targets: no errors.
- Not compiled: the macOS only files `Sources/Loom3D/Game3D.swift`, `Sources/Loom3D/ScenePlugin.swift` and `Tests/Loom3DTests/GameCore3DTests.swift`. They parse without syntax errors and no use of a removed name was found by text search. That is not a type check.

## FIRST

| Tests | Run | Skipped | Failed |
|---|---|---|---|
| Loom3DPortableTests.SceneDriverGameTests | 10 | 0 | 0 |
| LoomDesktopTests.ScenePhysicsTests, with the new click test | 6 | 0 | 0 |
| Loom3DPortableTests, complete | 206 | 0 | 0 |
| LoomDesktopTests, the other five classes with Scene in the name | 31 | 0 | 0 |

## Suites

| Suite | Run | Skipped | Failed |
|---|---|---|---|
| Root, complete | 7222 | 2 | 0 |

The two skipped tests are in CommandOutputFileTests: loomc is not built beside the test bundle.
