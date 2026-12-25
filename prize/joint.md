# KEY joint: does the zoom together with the second thread hold in time and memory?

Branch `check-joint-0` = 4d1b2330: the finished EXPERIMENT of the zoom plus the second thread, on the unchanged gpui fork. Throwaway code with switches, never a pull request. Without switches the program is main 156c80c6. Read prize/wall.md with all its corrections first: they hold here too (Cargo.lock is already right in this branch; it has its own tick mark and an empty shots.rs so that prepare.sh skips its hooks; pictures only through window.sh; tools/hold runs beside the program).

Three modes of ONE build, scene media-grid-zoom:
- off: no switch
- zoom: `LOOM_FLIGHT=5:LOOM_FLIGHT_SPLICE=1:LOOM_FLIGHT_WHEEL=1:LOOM_FLIGHT_ROWS=1`
- both: the same plus `LOOM_APART=1:GPUI_RENDERER=cpu`

Known on arm64 by instructions, mean of all 240 steps: main thread 10.48 (off), 3.24 (zoom), 1.99 (both). All threads together 9.72 (zoom), 9.76 (both), photo decoder left out. Pictures 240 of 240 equal in all three. Not measured by anybody: time, kernel time, memory.

1. Build, then one count of each mode, to see that the modes really switch (main thread, mean of 240).
2. Rounds the way tools/arena measures (tools/arena/README.md): 7 rounds in turns off, zoom, both, off again. Pinned to the same cores, nothing else running, no build beside it. Per mode the median and the scatter of: processMs / frames, main-thread CPU per step (sum of stages.cpuMs), p95 and p99 of the frame, peakMegabytes. A difference inside the scatter of off against off is no result.
3. User and system time of the process apart (getrusage or /proc/PID/stat at the end), context switches, and VmHWM with RssAnon at the end: what do the second X connection, the wake-ups and the second set of buffers cost?
4. A profile of the off mode with perf if the machine allows it: how much of processMs is the software Vulkan driver, how much the photo decoder, how much is ours. The driver share is the same for a native program that draws with Vulkan, so say what is left for us to win.
5. The answer in five lines: does "both" lower main-thread CPU in time as it does in instructions, does it raise frame time or p99, how many MB more.
