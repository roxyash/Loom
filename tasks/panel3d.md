Read VERIFY.md on this branch and follow it: check a finished branch of this fork, don't change it. Push results to verify-KEY early and often.

KEY: panel3d
COMMIT: 69a606c928a3cd487d7ab9855501cfae0601006a (branch desktop-panel3d)
BASE: faedf9889ca7de8c75d719b16ac743867a4e989c
WHAT: Panel3D(.texture) draws its content in a Scene3D in LoomDesktop, through the blending pass of #2782. Never compiled: report compile errors first, for every target.
FIRST: root, Loom3DPortableTests complete; Devkit/desktop, classes whose name contains Panel, Scene, Emitter, Sprite, Ascii, Mirror or Fill; Devkit/gpui, tests with panel, scene, sprite or blend in their name.
SUITES: root, Devkit/desktop and gpui, complete.
PICTURES: before and after, 900 x 600, Release: a Scene3D with a lit floor, two meshes and two Panel3D(.texture), one turned by 35 degrees and partly behind a mesh, one with a button; also panel-demo/cube.loom.
EXTRA: main-thread instructions per frame of a scene without panels, before and after. Show that testPanelsPastTheMemoryLimitKeepNoPicture fails without its fix.
