Read VERIFY.md on this branch and follow it: check a finished branch of this fork, don't change it. Push results to verify-KEY early and often.

KEY: game3d
COMMIT: a2d7aaebfeefb0a9d26f96961f20f0e51de85a57 (branch desktop-game3d, two commits)
BASE: 2ef072e4
WHAT: LoomDesktop gets the camera rules, navigate() and the path functions of Game3D that LoomUI has; the follow camera catches up after a state change moved its target. Never compiled: report compile errors first.
FIRST: 1. root, Loom3DPortableTests.SceneDriverGameTests (10 new tests); 2. Devkit/desktop, ScenePhysicsTests (new: testAClickSendsTheCharacterToThePointWithTheCameraBehindIt); 3. the rest of Loom3DPortableTests; 4. Devkit/desktop, every class with Scene in its name.
SUITES: root and Devkit/desktop complete, no gpui.
PICTURES: Release of BASE and COMMIT, --shot of game3d/walk.loom (this branch): at rest, one second after a tap on the far side of the gap, after the walk.
MUTATIONS, last: game3d/mutate-cloud.py (this branch), from the root of the checkout on COMMIT. Report every SURVIVED, BAD and COMPILE ERROR.
