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

The two skipped tests are in CommandOutputFileTests: the test finds no loomc beside the test bundle, also after `swift build --product loomc`.
| Devkit/desktop, complete | 2023 | 0 | 0 |

Test classes were spread over several processes of the same test bundle. HostInputTests and LinuxPortalTests are not part of the package without a PlatformServices checkout, so they did not run.

## Mutations

mutate-cloud.py, unchanged, 22 breaks: 20 caught, 2 SURVIVED, 0 BAD, 0 COMPILE ERROR.

- SURVIVED `navigate does not wake`. The walk still runs because `navAgents` alone keeps the clock on and each agent step kicks the physics. What is lost is the request to the host for a frame. No test counts that request.
- SURVIVED `rig keeps the old target`. No test changes `camera.follow` to another node while the camera has a dead zone, look ahead or bounds.

Both also survive the complete Loom3DPortableTests. `tests.patch` holds two tests that pass on a2d7aae (12 of 12 in the class) and catch one break each. It is a suggestion and is not on the branch.

## Pictures

Release builds of BASE and COMMIT with the flags of package.sh. The swift builds were packaged by hand and share one host library, because Devkit/gpui is the same in both. game3d/walk.loom compiled without a repair. Size 420x400, scale 2. The document has no tap handler on the scene, so the walk was started with `--tap go`. `pictures/all.png`: BASE above, COMMIT below.

| Moment | BASE | COMMIT |
|---|---|---|
| At rest | hero at the start | the same file, byte for byte |
| One second after Go | text says On the way, hero and camera have not moved | hero is on the first path, camera has moved a little |
| After the walk | the same file as one second after Go | hero stands on the blue mark at the far end, camera has followed, text says Arrived |

The one second pictures use ten waits of 0.1 s and repeat byte for byte. With waits of 1/60 s the run time of the capture is added and the hero is further along. The picture after the walk uses 900 waits of 1/60 s.
