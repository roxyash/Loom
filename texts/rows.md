On Linux and Windows, when a list or grid changes with an animation while it scrolls, a view that comes in from outside the window can fly at its old size while its content already has the new one, so the background shows beside the picture. In the app this needs another view in motion (a pulse) at that moment: rows that are reused from the last frame were right in most cases. No screen of the app changes the columns of a grid with an animation today.

**Cause.** A view outside the window is given up before its children are asked for their look, and an animated change left out every element without a look when it noted the old places. So the view started from its old place and its content stood at the end at once.

**Architecture.** Shared: LoomCore reports the places an animated change leaves, and one rule in Sources/LoomUI/Renderer/Painter.swift says which of them start a motion; an element that has a place and is not hidden now counts, painted or not.
Each system adds: nothing. Linux, Windows and the portable window of the Mac run the same line, the layers of the Mac do not go through it.

**Tested on Linux.** New test: a grid from 3 to 5 and from 5 to 3 columns, a wheel up and down before, in and after the change, with and without a change back before the end; every step with reused rows equals the step with all rows painted. It fails 28 times without the repair. The complete LoomDesktop suite passes, 4036 tests. media-grid-zoom and media-grid-fling, measured on main 6e5d415f: all 240 pictures of each are equal to main, main thread instructions 13.160 to 13.146 and 5.172 to 5.165 million a step, which is noise.

**Not repaired.** Views that are farther than 60 points outside when the change starts still come in with their content at its end, in both ways of painting: nothing keeps the old places of their content after the first frame.

**Not run:** macOS, Windows.
