# KEY clock: where the time of the main thread goes

Newest first. Times are ms per step of the main thread, 240 steps, cores 2 and 3, nothing else running, unless a line says otherwise.

## 0. State
**Done, all six steps.** In short:
- With the second thread on (check-mix-2) 9 of 12 conditions are met, main meets 7. Open: the fling's main thread (1.01 in the first five rounds, 1.18 in eight more) and the zoom's time of all threads (mean 1.16, p99 1.19).
- The time that instructions do not show is most likely cold code: in the simulation a step fetches about 1 MB of code again, GTK's stays in the 2 MB cache, and the thread halves it. The clock rules out the kernel, the driver's threads and (up to 5 %) the address table. It is not measured with counters, this machine has none.
- Pictures equal to main byte for byte in all 240 steps: check-mix-2 in the zoom, check-clock-1 in the zoom and the fling, each with the thread off and on. The search was not compared.
- check-clock-1 is correct as far as tested, but brings nothing that the clock can see.
- Not measured, next in line for the fling: the fling candidate (check-fling-4) together with the thread. It takes away the walk over resting rows that is half of what is left there.
- Not run: the full test suites of Rust and Swift on check-mix-2, the search's pictures, chat-fling-live and sticker-grid-fling.

## 9. The painted steps of the zoom and the key steps of the search (step 6)

Clock, ms of the main thread, mean over the steps of the per-step medians of the five rounds of section 5:

| steps | n | main | check-mix-2 off | on | GTK 4.20 |
|---|---|---|---|---|---|
| zoom, the change (2, 26, 50 ...) | 10 | 7.26 | 7.64 | 5.96 | 1.01 |
| zoom, the step after it | 10 | 4.73 | 3.02 | 1.51 | 3.32 |
| zoom, all others | 220 | 3.29 | 1.20 | 0.55 | 0.74 |
| search, a key | 24 | 7.67 | 7.59 | 6.36 | 7.99 |
| search, all others | 216 | 2.13 | 2.11 | 1.04 | 1.46 |

- **Zoom: only the change is dearer than GTK now.** GTK does a part of that work one step later, both steps together are 7.5 ms (on) against 4.3 ms. The ten changes are the reason for p95 and p99 in section 5, in the mean they are 0.13 ms of a step (3.2 ms more, ten times in 240).
- What a change is made of, thread on, under perf (8.11 ms): the painter 4.45, layout and state 2.17, the rest of Swift 0.65, the stage 0.19, everything else 0.65. The driver and wgpu are no part of it. Without the thread copies of photos into the atlas are another 0.51 ms, the thread takes them.
  Lines of d8b826d7: Animations.swift:1157 `shown`, Painter.swift:1514 `animated`, Typesetter.swift:1011 `measureText`, ClusterLine.swift:821 `breaker`. By function, a caller holds what it calls, so these do not add up: `Animations.shown` 1.58 (called by `Painter.animated`, 1.45), layout 2.33 with `settleVisibleRows` 0.93 and `realizeVisibleRows` 0.62, `applyChangedSlots` 0.51, retain 1.06 and release 0.87 over all of it, malloc 0.51.
- Search, a key, thread on, under perf (7.92 ms): measuring text (`Typesetter.measureText`) 2.56, of it splitting into clusters and lines 1.04 (`LoomClusterText.breaker` 0.93) and shaping 0.58; new values in the rows (`applyChangedSlots`) 1.61; retain 0.98. At 6.36 against 7.99 ms the key steps are below GTK already, with GTK's first shader builds (steps 0, 10 and 196) in its number.
- The search as a whole is met. p95 (1.60) is not, and that is these key steps against GTK's cheaper ones after the first.

Zoom, the ten changes:

### media-grid-zoom, off: 3 runs, 8.913 ms per step from samples, 1.745 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 4.167 | 3.640 | 0.000 | 0.173 | 0.307 | 0.047 |
| layout | 1.853 | 1.580 | 0.000 | 0.160 | 0.053 | 0.060 |
| photos and glyphs into the atlas | 0.747 | 0.147 | 0.027 | 0.020 | 0.513 | 0.040 |
| Swift, rest | 0.553 | 0.387 | 0.000 | 0.027 | 0.087 | 0.053 |
| other | 0.300 | 0.007 | 0.000 | 0.000 | 0.213 | 0.080 |
| stage: Rust calls of the painter | 0.227 | 0.220 | 0.000 | 0.000 | 0.000 | 0.007 |
| bench: pictures | 0.160 | 0.107 | 0.000 | 0.007 | 0.007 | 0.040 |
| GPUI Window::draw | 0.133 | 0.127 | 0.000 | 0.000 | 0.007 | 0.000 |
| wgpu encoding | 0.113 | 0.073 | 0.020 | 0.013 | 0.007 | 0.000 |
| write instances | 0.107 | 0.047 | 0.007 | 0.000 | 0.000 | 0.053 |
| submit | 0.080 | 0.040 | 0.000 | 0.000 | 0.000 | 0.040 |
| frame meter | 0.073 | 0.000 | 0.013 | 0.000 | 0.000 | 0.060 |
| wgpu poll | 0.073 | 0.007 | 0.020 | 0.027 | 0.000 | 0.020 |
| Loom scene into GPUI | 0.067 | 0.067 | 0.000 | 0.000 | 0.000 | 0.000 |
| renderer, rest | 0.067 | 0.020 | 0.000 | 0.007 | 0.013 | 0.027 |
| event loop and X11 | 0.060 | 0.047 | 0.000 | 0.000 | 0.000 | 0.013 |
| damage | 0.047 | 0.047 | 0.000 | 0.000 | 0.000 | 0.000 |
| Loom host in Rust | 0.033 | 0.033 | 0.000 | 0.000 | 0.000 | 0.000 |
| acquire | 0.027 | 0.013 | 0.013 | 0.000 | 0.000 | 0.000 |
| present | 0.013 | 0.013 | 0.000 | 0.000 | 0.000 | 0.000 |
| tick | 0.013 | 0.013 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 8.913 | 6.633 | 0.100 | 0.433 | 1.207 | 0.540 |

### media-grid-zoom, on: 3 runs, 8.113 ms per step from samples, 1.143 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 4.447 | 3.867 | 0.000 | 0.200 | 0.320 | 0.060 |
| layout | 2.167 | 1.867 | 0.000 | 0.160 | 0.087 | 0.053 |
| Swift, rest | 0.653 | 0.427 | 0.000 | 0.033 | 0.133 | 0.060 |
| other | 0.207 | 0.047 | 0.000 | 0.033 | 0.007 | 0.120 |
| stage: Rust calls of the painter | 0.187 | 0.187 | 0.000 | 0.000 | 0.000 | 0.000 |
| bench: pictures | 0.173 | 0.127 | 0.000 | 0.027 | 0.000 | 0.020 |
| event loop and X11 | 0.160 | 0.107 | 0.000 | 0.000 | 0.000 | 0.053 |
| photos and glyphs into the atlas | 0.047 | 0.047 | 0.000 | 0.000 | 0.000 | 0.000 |
| Loom host in Rust | 0.040 | 0.033 | 0.000 | 0.007 | 0.000 | 0.000 |
| tick | 0.020 | 0.020 | 0.000 | 0.000 | 0.000 | 0.000 |
| frame meter | 0.013 | 0.000 | 0.000 | 0.000 | 0.000 | 0.013 |
| sum | 8.113 | 6.727 | 0.000 | 0.460 | 0.547 | 0.380 |

### media-grid-zoom, gtk-4.20: 3 runs, 1.213 ms per step from samples, 1.040 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| scene of the program | 0.650 | 0.453 | 0.003 | 0.090 | 0.003 | 0.100 |
| GSK nodes to ops | 0.267 | 0.167 | 0.013 | 0.047 | 0.017 | 0.023 |
| present | 0.080 | 0.010 | 0.017 | 0.000 | 0.000 | 0.053 |
| wait and clean | 0.077 | 0.000 | 0.040 | 0.037 | 0.000 | 0.000 |
| frame meter | 0.050 | 0.007 | 0.020 | 0.000 | 0.003 | 0.020 |
| other | 0.037 | 0.030 | 0.003 | 0.003 | 0.000 | 0.000 |
| photo into texture | 0.023 | 0.020 | 0.000 | 0.000 | 0.000 | 0.003 |
| submit | 0.020 | 0.003 | 0.000 | 0.000 | 0.000 | 0.017 |
| acquire | 0.010 | 0.010 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 1.213 | 0.700 | 0.097 | 0.177 | 0.023 | 0.217 |

Search, the 24 keys (search = e31b8079 without the thread):

### search-typing, search: 3 runs, 9.214 ms per step from samples, 3.087 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 3.922 | 3.561 | 0.000 | 0.250 | 0.078 | 0.033 |
| layout | 2.303 | 2.122 | 0.000 | 0.144 | 0.031 | 0.006 |
| photos and glyphs into the atlas | 0.853 | 0.833 | 0.003 | 0.011 | 0.000 | 0.006 |
| other | 0.447 | 0.025 | 0.000 | 0.272 | 0.086 | 0.064 |
| Loom scene into GPUI | 0.275 | 0.272 | 0.000 | 0.000 | 0.000 | 0.003 |
| Swift, rest | 0.208 | 0.189 | 0.000 | 0.003 | 0.006 | 0.011 |
| damage | 0.169 | 0.164 | 0.000 | 0.000 | 0.000 | 0.006 |
| GPUI Window::draw | 0.125 | 0.122 | 0.000 | 0.003 | 0.000 | 0.000 |
| renderer, rest | 0.114 | 0.086 | 0.006 | 0.006 | 0.000 | 0.017 |
| wgpu encoding | 0.100 | 0.056 | 0.025 | 0.017 | 0.003 | 0.000 |
| submit | 0.100 | 0.033 | 0.011 | 0.003 | 0.000 | 0.053 |
| bench: pictures | 0.100 | 0.053 | 0.000 | 0.000 | 0.000 | 0.047 |
| frame meter | 0.089 | 0.011 | 0.017 | 0.000 | 0.000 | 0.061 |
| write instances | 0.081 | 0.031 | 0.000 | 0.006 | 0.000 | 0.044 |
| wgpu poll | 0.078 | 0.014 | 0.033 | 0.031 | 0.000 | 0.000 |
| Loom host in Rust | 0.069 | 0.011 | 0.000 | 0.058 | 0.000 | 0.000 |
| event loop and X11 | 0.064 | 0.036 | 0.006 | 0.003 | 0.000 | 0.019 |
| stage: Rust calls of the painter | 0.044 | 0.042 | 0.000 | 0.000 | 0.000 | 0.003 |
| tick | 0.039 | 0.039 | 0.000 | 0.000 | 0.000 | 0.000 |
| acquire | 0.028 | 0.011 | 0.017 | 0.000 | 0.000 | 0.000 |
| present | 0.006 | 0.006 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 9.214 | 7.717 | 0.117 | 0.806 | 0.203 | 0.372 |

### search-typing, on: 3 runs, 7.922 ms per step from samples, 2.040 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 4.156 | 3.728 | 0.000 | 0.286 | 0.072 | 0.069 |
| layout | 2.297 | 2.100 | 0.000 | 0.117 | 0.044 | 0.036 |
| photos and glyphs into the atlas | 0.550 | 0.544 | 0.000 | 0.003 | 0.000 | 0.003 |
| other | 0.339 | 0.022 | 0.000 | 0.164 | 0.056 | 0.097 |
| Swift, rest | 0.200 | 0.192 | 0.000 | 0.003 | 0.006 | 0.000 |
| bench: pictures | 0.122 | 0.047 | 0.000 | 0.000 | 0.003 | 0.072 |
| event loop and X11 | 0.092 | 0.028 | 0.006 | 0.003 | 0.000 | 0.056 |
| Loom host in Rust | 0.083 | 0.025 | 0.000 | 0.050 | 0.000 | 0.008 |
| stage: Rust calls of the painter | 0.042 | 0.042 | 0.000 | 0.000 | 0.000 | 0.000 |
| tick | 0.036 | 0.028 | 0.000 | 0.003 | 0.000 | 0.006 |
| frame meter | 0.006 | 0.000 | 0.000 | 0.000 | 0.000 | 0.006 |
| sum | 7.922 | 6.756 | 0.006 | 0.628 | 0.181 | 0.353 |

### search-typing, gtk-4.20: 3 runs, 10.940 ms per step from samples, 2.798 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| GSK nodes to ops | 6.635 | 0.701 | 4.754 | 0.831 | 0.115 | 0.233 |
| scene of the program | 3.393 | 2.803 | 0.004 | 0.425 | 0.031 | 0.131 |
| photo into texture | 0.343 | 0.297 | 0.003 | 0.026 | 0.015 | 0.001 |
| other | 0.258 | 0.169 | 0.000 | 0.008 | 0.079 | 0.001 |
| present | 0.112 | 0.039 | 0.024 | 0.006 | 0.000 | 0.044 |
| frame meter | 0.071 | 0.011 | 0.021 | 0.000 | 0.000 | 0.039 |
| wait and clean | 0.064 | 0.000 | 0.022 | 0.042 | 0.000 | 0.000 |
| submit | 0.035 | 0.003 | 0.010 | 0.000 | 0.000 | 0.022 |
| acquire | 0.017 | 0.008 | 0.006 | 0.001 | 0.001 | 0.000 |
| GTK widgets and clock | 0.013 | 0.013 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 10.940 | 4.044 | 4.843 | 1.339 | 0.242 | 0.472 |

## 8. check-clock-1: the bookkeeping of the pictures (step 5), no gain on the clock

`check-clock-1` 2669197e, on check-mix-2 d8b826d7, one commit in media.rs. `sweep` walked over every picture ever opened in every frame. Now it visits those that were painted or went to rest less than three frames ago, all others every eighth frame, and looks for pictures to shrink every eighth frame.

- perf, thread on, ms per step in `sweep`: fling 0.044 to 0.025, zoom 0.062 to 0.039.
- **On the clock it cannot be seen**, eight rounds in turns (`scripts/sweep.sh`, `scripts/clean.py`):

| scene | rounds used | side | main thread mean, ms | / mix-on | / GTK 4.20 |
|---|---|---|---|---|---|
| media-grid-fling | 8 of 8 | mix-on | 1.400 | 1.000 (1.00 to 1.00) | 1.176 (1.09 to 1.30) |
| media-grid-fling | 8 of 8 | mix-on-again | 1.351 | 1.004 (0.90 to 1.13) | 1.204 (1.11 to 1.30) |
| media-grid-fling | 8 of 8 | sweep-on | 1.352 | 0.999 (0.91 to 1.02) | 1.168 (1.05 to 1.27) |
| media-grid-fling | 8 of 8 | gtk-4.20 | 1.152 | 0.850 (0.77 to 0.91) | 1.000 (1.00 to 1.00) |
| media-grid-zoom | 8 of 8 | mix-on | 0.820 | 1.000 (1.00 to 1.00) | 0.965 (0.91 to 1.01) |
| media-grid-zoom | 8 of 8 | mix-on-again | 0.822 | 1.002 (0.98 to 1.07) | 0.974 (0.94 to 1.01) |
| media-grid-zoom | 8 of 8 | sweep-on | 0.799 | 0.987 (0.94 to 1.04) | 0.944 (0.92 to 1.00) |
| media-grid-zoom | 8 of 8 | gtk-4.20 | 0.853 | 1.036 (0.99 to 1.10) | 1.000 (1.00 to 1.00) |

  The same package against itself lies between 0.90 and 1.13 in the fling and 0.98 and 1.07 in the zoom, the change at 1.00 and 0.99. So there is no measured gain and it is not worth a place in the pull request by itself. To see 0.02 ms of 1.4 many more rounds would be needed.
- Pictures (`window.sh`, against main): zoom 240 of 240 equal with the thread off, 240 of 240 with it on. Fling: 240 of 240 and 240 of 240. Byte for byte.
- `cargo test --lib --features capture`, only `desktop::media`: 106 of 106 pass. The rest of the suite and the Swift tests were not run.
- A first run of five rounds (data/sweep-noisy) is thrown away: single plays of ALL programs, GTK too, took 4 to 12 ms in place of 1 while nothing else ran here. The kernel counted 29 s of time that the host took away since the start. `rounds.py` now writes that time for each play ("stolen"), and clean.py uses a round only if no play lost 1 % or more. In the eight rounds no play did. The runs of sections 2 and 5 did not have this check; their rounds lie close together.

## 6. What the second thread leaves on the main thread (check-mix-2, on)

**Gone from it: wgpu poll, encoding, submit, acquire, present, the renderer, writing the instances, the damage, GPUI's painting of the scene: all 0.000 ms.** Of the atlas part 0.010 (fling), 0.002 (zoom) and 0.082 ms (search) stay, those are glyphs that the main thread still measures or prepares. What is left is Swift (walk, layout, tick), the stage, the event loop and the bench's pictures. Three runs per scene, perf as in 3c (perf makes the steps dearer: 1.61 against 1.23 ms in the fling).

### media-grid-fling, on: 3 runs, 1.591 ms per step from samples, 1.613 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 0.860 | 0.818 | 0.000 | 0.014 | 0.024 | 0.003 |
| stage: Rust calls of the painter | 0.128 | 0.124 | 0.000 | 0.002 | 0.000 | 0.002 |
| layout | 0.117 | 0.109 | 0.000 | 0.006 | 0.001 | 0.001 |
| bench: pictures | 0.095 | 0.081 | 0.000 | 0.005 | 0.001 | 0.007 |
| event loop and X11 | 0.095 | 0.051 | 0.003 | 0.000 | 0.000 | 0.040 |
| tick | 0.094 | 0.088 | 0.000 | 0.002 | 0.002 | 0.002 |
| Swift, rest | 0.090 | 0.089 | 0.000 | 0.000 | 0.001 | 0.000 |
| other | 0.060 | 0.008 | 0.000 | 0.007 | 0.026 | 0.019 |
| Loom host in Rust | 0.036 | 0.035 | 0.000 | 0.001 | 0.000 | 0.000 |
| photos and glyphs into the atlas | 0.010 | 0.010 | 0.000 | 0.000 | 0.000 | 0.000 |
| frame meter | 0.008 | 0.000 | 0.001 | 0.000 | 0.000 | 0.007 |
| sum | 1.591 | 1.414 | 0.004 | 0.036 | 0.055 | 0.082 |

### media-grid-zoom, on: 3 runs, 1.096 ms per step from samples, 1.143 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 0.307 | 0.276 | 0.000 | 0.010 | 0.018 | 0.003 |
| stage: Rust calls of the painter | 0.198 | 0.135 | 0.000 | 0.003 | 0.000 | 0.061 |
| event loop and X11 | 0.144 | 0.079 | 0.003 | 0.001 | 0.000 | 0.061 |
| Loom host in Rust | 0.120 | 0.118 | 0.000 | 0.001 | 0.001 | 0.001 |
| layout | 0.097 | 0.084 | 0.000 | 0.007 | 0.004 | 0.002 |
| Swift, rest | 0.080 | 0.069 | 0.000 | 0.002 | 0.006 | 0.003 |
| other | 0.057 | 0.007 | 0.000 | 0.011 | 0.015 | 0.024 |
| tick | 0.045 | 0.037 | 0.000 | 0.003 | 0.000 | 0.005 |
| bench: pictures | 0.037 | 0.029 | 0.000 | 0.003 | 0.001 | 0.004 |
| frame meter | 0.009 | 0.001 | 0.001 | 0.000 | 0.000 | 0.008 |
| photos and glyphs into the atlas | 0.002 | 0.002 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 1.096 | 0.837 | 0.005 | 0.038 | 0.044 | 0.172 |

### search-typing, on: 3 runs, 2.010 ms per step from samples, 2.040 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 1.236 | 1.122 | 0.000 | 0.061 | 0.042 | 0.011 |
| layout | 0.328 | 0.294 | 0.000 | 0.025 | 0.005 | 0.004 |
| Swift, rest | 0.084 | 0.081 | 0.000 | 0.002 | 0.001 | 0.000 |
| event loop and X11 | 0.082 | 0.041 | 0.002 | 0.000 | 0.000 | 0.039 |
| photos and glyphs into the atlas | 0.082 | 0.080 | 0.000 | 0.001 | 0.000 | 0.001 |
| other | 0.067 | 0.009 | 0.000 | 0.024 | 0.008 | 0.025 |
| stage: Rust calls of the painter | 0.039 | 0.039 | 0.000 | 0.001 | 0.000 | 0.000 |
| bench: pictures | 0.029 | 0.015 | 0.000 | 0.000 | 0.001 | 0.013 |
| tick | 0.027 | 0.025 | 0.000 | 0.001 | 0.001 | 0.001 |
| Loom host in Rust | 0.027 | 0.019 | 0.000 | 0.007 | 0.001 | 0.001 |
| frame meter | 0.008 | 0.000 | 0.001 | 0.000 | 0.000 | 0.007 |
| sum | 2.010 | 1.724 | 0.003 | 0.122 | 0.059 | 0.102 |

### Misses in a resting step of the fling, thread on
`cache.sh media-grid-fling 20 5` with `ON="LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0"`, main thread, per step:

| side | M instructions | I1 misses | code not in 2 MB | data not in 2 MB |
|---|---|---|---|---|
| check-mix-2 off | 3.881 | 71120 | 16532 | 18051 |
| check-mix-2 on | 2.906 | 57641 | 7712 | 12222 |
| 5713b46a (no thread) | 1.455 | 30014 | 16320 | 13412 |
| GTK 4.20 | 0.504 | 10549 | 1658 | 1369 |

The code that has to be fetched falls to less than half (16,532 to 7,712 lines), all of them together from 34,600 to 19,900. It does not fit yet. The simulation has one 2 MB cache for all threads, on the machine the render thread has its own core and its own 2 MB, so the true number for "on" should be lower than this. The data of "on" is the walk over the rows (retain, header pins, style stamps of each element): 5713b46a does not make that walk in resting steps, so the fling candidate and the thread should add up. Not measured together.

### Pictures of the zoom, thread on
`window.sh media-grid-zoom main mix mix:LOOM_APART=1:GPUI_RENDERER=cpu:LOOM_APART_WAIT=1:LOOM_APART_STATS=1`: **240 of 240 steps equal to main, byte for byte**, 304 jobs of the thread sent and presented. KEY thread had differences of one or two levels in 234 steps with check-thread, here there are none.

## 7. The list for the fling: what LoomDesktop pays per step and GTK does not (step 4)

ms from the resting and the whole steps of 3c and 6, under perf. "Thread" = the second thread takes it off the main thread, nobody saves it.

| what | ms per step | where | whose, and what helps |
|---|---|---|---|
| walk of the painter over rows that did not change | 0.86 with check-mix-2 on, 0.39 with 5713b46a | Painter.swift:955 `drawAfresh`, :799 `drawOnce`, `replay` (lines of d8b826d7) | ours, check-fling-4 (KEY fling) has it |
| wgpu frees the command buffer and the descriptor sets of the last frame | 0.107 | gpui_renderer_wgpu group_targets.rs `prepare` calls `Device::poll` | pinned fork and driver: every descriptor set of llvmpipe is an mmap and a munmap. Thread |
| wgpu encoding, submit, renderer, instances, acquire, present | 0.337 | wgpu_renderer.rs `draw` | pinned fork. Thread. GTK pays for the same work about as much: 0.62 ms for nodes to ops, submit, wait and present in a resting step |
| GPUI's own frame, damage, scene to GPUI | 0.185 | Window::draw | pinned fork. Thread |
| layout and state | 0.10 to 0.12 | LayoutSession.swift:258 `settleVisibleRows`, :320 `realizeVisibleRows`, Runtime.swift:5024 `applyChangedSlots` | ours, mostly in scroll steps |
| event loop and X11 | 0.075 to 0.095 | calloop, epoll, timerfd | GTK has its own (poll, ppoll, recvmsg), about the same |
| **bookkeeping of the pictures** | **0.044 (fling, on), 0.062 (zoom, on)** | media.rs:834 `sweep`, :778 `retire_idle`, `shrink_unseen` | **ours, nobody has it yet: check-clock-1, section 8** |
| pictures of the bench | 0.06 to 0.10 | BenchPictures.swift | bench |
| stopwatch of the bench | about 0.015 | StageTimes.swift:109 | bench, 14 system calls per step |

## 5. The table of the issue: check-mix-2 with the second thread off and on, against GTK 4.20 (17:32 to 17:41 UTC)

**With the second thread on 9 of 12 conditions are met, main meets 7.** Main thread mean is met in the zoom (0.95, all five rounds) and the search (0.74, all five). In the fling it is NOT met: 1.01 (0.95 to 1.04) in these five rounds, but 1.18 and 1.20 (1.09 to 1.30) in eight more rounds of the same package half an hour later (section 8). Read the fling as 1.0 to 1.2, not as level. The zoom held in the repeat: 0.97 (0.91 to 1.01). Not met: the time of all threads in the zoom, mean 1.16 and p99 1.19, with and without the thread.

`scripts/mix.sh`, 5 rounds in turns, cores 2 and 3, nothing else running. check-mix-2 d8b826d7 compiled as it is, there is no check-mix-3. main bed25979, fling 5713b46a, search e31b8079. off = no switch, on = `LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0`. Each cell: median in ms or MB, then the ratio to GTK as median of the ratios of one round (least to greatest). Raw: data/mix.

| scene | condition | GTK 4.20 | main | off | on | fling | search |
|---|---|---|---|---|---|---|---|
| media-grid-zoom | frame time, all threads, mean | 40.27 | 50.54: 1.26 (1.24 to 1.27) **not met** | 46.90: 1.16 (1.13 to 1.19) **not met** | 46.78: 1.16 (1.16 to 1.18) **not met** |  |  |
| media-grid-zoom | frame time, all threads, p99 | 66.37 | 77.24: 1.19 (1.13 to 1.34) **not met** | 78.94: 1.20 (1.16 to 1.30) **not met** | 76.98: 1.19 (1.13 to 1.23) **not met** |  |  |
| media-grid-zoom | main thread, mean | 0.86 | 3.52: 4.13 (3.99 to 4.20) **not met** | 1.56: 1.81 (1.73 to 1.91) **not met** | 0.82: 0.95 (0.95 to 0.97) met |  |  |
| media-grid-zoom | peak memory | 374.47 | 325.34: 0.87 (0.86 to 0.87) met | 333.85: 0.89 (0.89 to 0.90) met | 340.67: 0.91 (0.90 to 0.91) met |  |  |
| media-grid-fling | frame time, all threads, mean | 79.38 | 26.10: 0.33 (0.33 to 0.33) met | 24.31: 0.31 (0.30 to 0.31) met | 24.82: 0.31 (0.30 to 0.32) met | 23.78: 0.30 (0.30 to 0.31) met |  |
| media-grid-fling | frame time, all threads, p99 | 228.96 | 69.57: 0.31 (0.28 to 0.32) met | 64.84: 0.28 (0.26 to 0.29) met | 65.40: 0.29 (0.27 to 0.29) met | 64.49: 0.28 (0.26 to 0.29) met |  |
| media-grid-fling | main thread, mean | 1.21 | 1.99: 1.64 (1.63 to 1.65) **not met** | 1.90: 1.58 (1.53 to 1.61) **not met** | 1.23: 1.01 (0.95 to 1.04) **not met**, some rounds the other way | 1.47: 1.22 (1.21 to 1.24) **not met** |  |
| media-grid-fling | peak memory | 369.65 | 275.89: 0.75 (0.75 to 0.75) met | 284.28: 0.77 (0.77 to 0.77) met | 283.85: 0.77 (0.76 to 0.77) met | 282.84: 0.77 (0.76 to 0.77) met |  |
| search-typing | frame time, all threads, mean | 10.42 | 9.72: 0.94 (0.92 to 1.03) met, some rounds the other way | 9.71: 0.93 (0.91 to 0.96) met | 9.69: 0.93 (0.91 to 0.94) met |  | 9.40: 0.92 (0.89 to 0.94) met |
| search-typing | frame time, all threads, p99 | 35.53 | 22.19: 0.64 (0.62 to 0.76) met | 22.65: 0.64 (0.62 to 0.66) met | 22.38: 0.64 (0.62 to 0.68) met |  | 22.73: 0.66 (0.62 to 0.69) met |
| search-typing | main thread, mean | 2.13 | 2.63: 1.25 (1.21 to 1.48) **not met** | 2.64: 1.22 (1.22 to 1.28) **not met** | 1.57: 0.74 (0.71 to 0.75) met |  | 2.46: 1.17 (1.13 to 1.24) **not met** |
| search-typing | peak memory | 239.34 | 200.44: 0.84 (0.84 to 0.84) met | 209.65: 0.88 (0.88 to 0.88) met | 207.97: 0.87 (0.87 to 0.87) met |  | 210.15: 0.88 (0.88 to 0.88) met |

Met: main 7 of 12, off 7 of 12, on 9 of 12, fling 3 of 4, search 3 of 4.

- **check-mix-2 does not hold the fling candidate.** Alone, without the thread, 5713b46a takes the fling from main's 1.64 to 1.22. The thread takes off's 1.58 to 1.01. The two were not measured together.
- The thread moves time, it does not save any: all threads on / off is 1.01, 1.01 and 0.98.
- Zoom, all threads: 6.5 ms more than GTK (46.78 against 40.27). By thread, median of the rounds: the driver's threads 42.29 against 38.61 (of it the pixels, llvmpipe, 38.9 against 35.0 in round 1), the worker that scales the photos of the bench 2.92 against 0.79 (other code in the GTK program, belongs to the bench), the rest is Loom's render thread, about 0.8. Main thread level. Without the photo workers the ratio would be about 1.11, so the condition hangs on the pixels the driver fills.
- off against main in the zoom, all threads: 0.90 to 0.95 of one round. About 2.0 ms of the 3.6 are the main thread, 1.6 ms the driver's threads (44.06 to 42.43). The boxes under photos were not measured alone. (A first version of this page gave the whole gain to them, that was wrong.)
- Peak memory of on in the zoom: 7 MB above off here, KEY thread had 36 MB on its own machine. Still 0.91 of GTK.
- p95 of the main thread stays above GTK with the thread too (fling 1.19, zoom 1.42, search 1.60), and so does the zoom's p99 (1.35).

Pictures of the zoom, thread off, `tools/window.sh media-grid-zoom main main+ mix`: 240 of 240 steps equal to main, byte for byte, main against main too.

| scene | value | on | off | on / off | gtk-4.20 | on / gtk-4.20 |
|---|---|---|---|---|---|---|
| media-grid-fling | main thread, median | 0.90 | 1.54 | 0.58 (0.55 to 0.60) | 0.69 | 1.34 (1.21 to 1.37) |
| media-grid-fling | main thread, mean | 1.23 | 1.90 | 0.65 (0.62 to 0.66) | 1.21 | 1.01 (0.95 to 1.04) |
| media-grid-fling | main thread, p95 | 2.69 | 3.57 | 0.75 (0.73 to 0.78) | 2.26 | 1.19 (1.11 to 1.23) |
| media-grid-fling | main thread, p99 | 3.08 | 4.02 | 0.76 (0.73 to 0.80) | 18.04 | 0.17 (0.15 to 0.18) |
| media-grid-fling | all threads but the driver's, mean | 3.86 | 3.79 | 1.02 (0.98 to 1.05) | 1.76 | 2.20 (2.07 to 2.26) |
| media-grid-fling | all threads, mean | 24.82 | 24.31 | 1.01 (0.97 to 1.03) | 79.38 | 0.31 (0.30 to 0.32) |
| media-grid-fling | all threads, p99 | 65.40 | 64.84 | 1.01 (0.96 to 1.08) | 228.96 | 0.29 (0.27 to 0.29) |
| media-grid-fling | threads of the driver, mean | 20.96 | 20.54 | 1.01 (0.97 to 1.02) | 77.62 | 0.27 (0.26 to 0.27) |
| media-grid-fling | peak memory, MB | 283.85 | 284.28 | 1.00 (0.99 to 1.00) | 369.65 | 0.77 (0.76 to 0.77) |
| media-grid-zoom | main thread, median | 0.42 | 1.07 | 0.39 (0.37 to 0.41) | 0.63 | 0.64 (0.63 to 0.68) |
| media-grid-zoom | main thread, mean | 0.82 | 1.56 | 0.53 (0.49 to 0.55) | 0.86 | 0.95 (0.95 to 0.97) |
| media-grid-zoom | main thread, p95 | 2.38 | 4.73 | 0.50 (0.44 to 0.70) | 1.61 | 1.42 (1.34 to 1.84) |
| media-grid-zoom | main thread, p99 | 6.99 | 9.77 | 0.72 (0.68 to 0.82) | 5.63 | 1.35 (1.21 to 1.39) |
| media-grid-zoom | all threads but the driver's, mean | 4.57 | 4.47 | 1.03 (1.00 to 1.04) | 1.65 | 2.75 (2.70 to 2.83) |
| media-grid-zoom | all threads, mean | 46.78 | 46.90 | 1.01 (0.98 to 1.02) | 40.27 | 1.16 (1.16 to 1.18) |
| media-grid-zoom | all threads, p99 | 76.98 | 78.94 | 0.99 (0.87 to 1.00) | 66.37 | 1.19 (1.13 to 1.23) |
| media-grid-zoom | threads of the driver, mean | 42.29 | 42.43 | 1.01 (0.97 to 1.02) | 38.61 | 1.10 (1.09 to 1.11) |
| media-grid-zoom | peak memory, MB | 340.67 | 333.85 | 1.02 (1.00 to 1.03) | 374.47 | 0.91 (0.90 to 0.91) |
| search-typing | main thread, median | 0.87 | 2.10 | 0.41 (0.39 to 0.43) | 1.23 | 0.69 (0.66 to 0.73) |
| search-typing | main thread, mean | 1.57 | 2.64 | 0.59 (0.58 to 0.62) | 2.13 | 0.74 (0.71 to 0.75) |
| search-typing | main thread, p95 | 5.60 | 7.20 | 0.74 (0.71 to 0.80) | 3.47 | 1.60 (1.28 to 1.72) |
| search-typing | main thread, p99 | 9.44 | 10.79 | 0.87 (0.85 to 0.98) | 23.33 | 0.40 (0.38 to 0.45) |
| search-typing | all threads but the driver's, mean | 2.72 | 2.65 | 1.02 (1.00 to 1.06) | 2.13 | 1.29 (1.24 to 1.30) |
| search-typing | all threads, mean | 9.69 | 9.71 | 0.98 (0.98 to 1.02) | 10.42 | 0.93 (0.91 to 0.94) |
| search-typing | all threads, p99 | 22.38 | 22.65 | 1.02 (0.97 to 1.04) | 35.53 | 0.64 (0.62 to 0.68) |
| search-typing | threads of the driver, mean | 6.95 | 7.06 | 0.97 (0.97 to 1.01) | 8.31 | 0.84 (0.81 to 0.85) |
| search-typing | peak memory, MB | 207.97 | 209.65 | 0.99 (0.99 to 0.99) | 239.34 | 0.87 (0.87 to 0.87) |

| scene | side | thread clock, ms | user, ms | system, ms | minor faults | major faults | voluntary switches | involuntary switches |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | main | 1.99 | 1.79 | 0.16 | 2.09 | 0.00 | 3.77 | 0.15 |
| media-grid-fling | off | 1.90 | 1.73 | 0.18 | 2.04 | 0.00 | 3.80 | 0.12 |
| media-grid-fling | on | 1.23 | 1.13 | 0.06 | 0.26 | 0.00 | 1.84 | 0.12 |
| media-grid-fling | gtk-4.20 | 1.21 | 0.90 | 0.31 | 50.65 | 0.00 | 5.52 | 0.15 |
| media-grid-zoom | main | 3.52 | 3.32 | 0.23 | 28.49 | 0.00 | 3.71 | 0.32 |
| media-grid-zoom | off | 1.56 | 1.29 | 0.24 | 29.05 | 0.00 | 3.67 | 0.23 |
| media-grid-zoom | on | 0.82 | 0.70 | 0.10 | 16.05 | 0.00 | 3.15 | 0.05 |
| media-grid-zoom | gtk-4.20 | 0.86 | 0.66 | 0.21 | 75.92 | 0.00 | 5.02 | 0.09 |
| search-typing | main | 2.63 | 2.48 | 0.14 | 9.53 | 0.00 | 3.92 | 0.03 |
| search-typing | off | 2.64 | 2.48 | 0.15 | 9.59 | 0.00 | 3.94 | 0.03 |
| search-typing | on | 1.57 | 1.54 | 0.07 | 3.52 | 0.00 | 1.29 | 0.02 |
| search-typing | gtk-4.20 | 2.13 | 2.00 | 0.17 | 21.62 | 0.00 | 5.25 | 0.10 |

## 4. The step of LoomDesktop does not fit into the 2 MB cache of its core, GTK's does (step 3d)

Same simulation as in section 3, `cache.sh SCENE FIRST 5`, main thread, five steps, per step. "Not in 2 MB" = lines of 64 bytes that had to come from the shared cache.

| scene, steps | side | M instructions | I1 misses | code not in 2 MB | data not in 2 MB |
|---|---|---|---|---|---|
| fling, resting 20 to 24 | 5713b46a | 1.455 | 30014 | 16320 | 13412 |
| fling, resting 20 to 24 | GTK 4.20 | 0.504 | 10549 | 1658 | 1369 |
| the same, LP_NO_RAST=1 | main | 4.597 | 80210 | 18580 | 49023 |
| the same, LP_NO_RAST=1 | 5713b46a | 3.255 | 49152 | 18465 | 45385 |
| the same, LP_NO_RAST=1 | GTK 4.20 | 0.490 | 9612 | 1566 | 1225 |
| search 63 to 67 | e31b8079 | 6.844 | 94222 | 15815 | 29274 |
| search 63 to 67 | GTK 4.20 | 2.131 | 18101 | 5322 | 10808 |

- GTK runs 0.5 M instructions and finds nearly all of its code in the cache from step to step. LoomDesktop fetches about 1 MB of code again in every step, and it does so with and without the pixel threads, so its own step pushes itself out. main and 5713b46a fetch the same amount of code: fewer rounds through a loop do not make the code smaller. That is why half of the instructions was not half of the time.
- In the runs without pixels photos arrived in these steps for LoomDesktop (more instructions and data), so read only the code column of them.
- The dearest single function by misses is memcpy, then media.rs `retire_idle` (847 lines per step) and `shrink_unseen` (311): `sweep` walks over every picture that the document ever opened in every frame. No other function stands out, 2,566 functions have misses.

By owner, 5713b46a, fling, resting steps:

| owner | M instructions | code not in 2 MB | data not in 2 MB |
|---|---|---|---|
| wgpu | 0.139 | 3262 | 1115 |
| GPUI | 0.207 | 3245 | 1612 |
| Swift LoomDesktop | 0.132 | 2774 | 1587 |
| libc, driver, rest | 0.391 | 1530 | 4389 |
| Swift LoomCore | 0.072 | 1376 | 943 |
| stage and host of Loom in Rust | 0.123 | 1322 | 2485 |
| GPUI renderer | 0.025 | 1141 | 190 |
| glyphs | 0.064 | 769 | 192 |
| Swift runtime and library | 0.287 | 481 | 761 |
| GPUI Linux and event loop | 0.005 | 247 | 114 |
| Rust library | 0.010 | 173 | 24 |

## 3. First split of the fling and the search (step 3, the build of check-mix-2 runs beside the reading, not beside a clock)

**Where the time is that the instructions do not show: cold code and cold data, not the kernel, not the driver, not the photos.** A step comes once every 10 to 20 ms and walks once through a lot of different code. `cache.sh media-grid-fling 20 5` (simulated: 32 KB I1, 48 KB D1, 2 MB as the L2 of one core; five resting steps of 5713b46a, main thread, per step):

| code | M instructions | I1 misses | D1 misses | code not in 2 MB | data not in 2 MB |
|---|---|---|---|---|---|
| all | 1.455 | 30014 | 25237 | 16320 | 13412 |
| libloom_gpui.so (stage, GPUI, wgpu) | 0.578 | 16951 | 11065 | 10322 | 5779 |
| LoomDesktop (Swift) | 0.492 | 8763 | 5665 | 4711 | 3322 |
| libc | 0.312 | 1837 | 6779 | 331 | 3059 |
| driver | 0.054 | 2172 | 1506 | 825 | 1122 |

16,320 lines of 64 bytes are 1 MB of code per step, 29,700 lines in all. The simulation says how many misses, not what one costs. This is a simulation of one shared cache, not a measurement of this processor (it has no counters for guests).

What speaks for it on the clock, all of 5713b46a in the fling:
- main 5.244 M to 5713b46a 2.595 M instructions (counted by KEY fling, verify-fling section 5) saves only 0.35 ms (1.77 to 1.42). If the time is a straight line of the instructions, about 1.1 ms are there without any of them. The instructions that went were the cheap ones, loops over warm data.
- `noraster.sh`, LP_NO_RAST=1, 3 rounds: the driver fills no pixels, so nothing pushes the main thread out of the caches or off its core. Main thread mean: main 1.73 (1.77 with pixels), 5713b46a 1.41 (1.42), GTK 1.17 (1.20). The neighbours are not it. (Zoom and search are even a little dearer without pixels, the steps then follow each other in another rhythm.)
- Huge pages, 4 rounds, `hugetext.c`: heap 1.32, code 1.29, both 1.28, none 1.35 ms; 27 to 56 MB more memory. Rounds overlap (1.25 to 1.37 against 1.32 to 1.38). So misses of the address table are at most about 5 %.
- Kernel: section 2, below GTK in every scene.

### By kind of step, fling, mean (median) in ms from the five rounds of section 2
| kind | steps | main | 5713b46a | GTK 4.20 |
|---|---|---|---|---|
| scroll | 60 | 2.78 (2.70) | 2.45 (2.45) | 2.27 (1.80) |
| rest | 146 | 1.37 (1.33) | 0.96 (0.92) | 0.73 (0.54) |
| rest with a new selection | 28 | 1.83 (1.72) | 1.46 (1.36) | 0.94 (0.91) |
| landing | 6 | 2.39 (2.40) | 2.11 (2.17) | 1.57 (1.76) |

GTK's mean holds three steps of 20 to 22 ms (0, 14, 48) in which it compiles shaders for the first time (0.26 ms of its 1.20). In the search it is steps 0, 196 and 10 with 96, 70 and 23 ms. That is GTK's own cost, but it hides how cheap its other steps are.

### 3c. Parts of a step (perf, cpu-clock, main thread, ms per step)
perf makes the steps dearer (thread clock under perf in the head of each table), so read the shares and compare the lines, not the sums with section 2. Rules in scripts/split.py. libvulkan_lvp of GTK has no symbols here.

### media-grid-fling, main: 4 runs, 2.303 ms per step from samples, 2.314 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 0.779 | 0.745 | 0.000 | 0.014 | 0.018 | 0.002 |
| stage: Rust calls of the painter | 0.146 | 0.131 | 0.000 | 0.003 | 0.012 | 0.001 |
| bench: pictures | 0.114 | 0.096 | 0.000 | 0.006 | 0.001 | 0.010 |
| GPUI Window::draw | 0.111 | 0.107 | 0.000 | 0.002 | 0.002 | 0.000 |
| wgpu poll | 0.108 | 0.023 | 0.031 | 0.024 | 0.000 | 0.030 |
| layout | 0.106 | 0.101 | 0.000 | 0.004 | 0.000 | 0.000 |
| renderer, rest | 0.104 | 0.065 | 0.004 | 0.007 | 0.002 | 0.026 |
| wgpu encoding | 0.101 | 0.067 | 0.016 | 0.015 | 0.003 | 0.000 |
| submit | 0.091 | 0.033 | 0.012 | 0.008 | 0.001 | 0.039 |
| Loom scene into GPUI | 0.083 | 0.081 | 0.000 | 0.001 | 0.000 | 0.000 |
| event loop and X11 | 0.082 | 0.054 | 0.003 | 0.005 | 0.000 | 0.021 |
| tick | 0.081 | 0.077 | 0.000 | 0.001 | 0.001 | 0.002 |
| photos and glyphs into the atlas | 0.079 | 0.072 | 0.003 | 0.003 | 0.001 | 0.000 |
| Swift, rest | 0.076 | 0.074 | 0.000 | 0.001 | 0.001 | 0.000 |
| frame meter | 0.067 | 0.009 | 0.011 | 0.001 | 0.000 | 0.045 |
| other | 0.046 | 0.006 | 0.000 | 0.018 | 0.017 | 0.004 |
| write instances | 0.037 | 0.016 | 0.003 | 0.001 | 0.002 | 0.015 |
| damage | 0.029 | 0.027 | 0.000 | 0.002 | 0.000 | 0.000 |
| acquire | 0.027 | 0.016 | 0.008 | 0.002 | 0.000 | 0.000 |
| Loom host in Rust | 0.026 | 0.025 | 0.000 | 0.001 | 0.000 | 0.000 |
| present | 0.010 | 0.007 | 0.001 | 0.001 | 0.001 | 0.000 |
| sum | 2.303 | 1.833 | 0.092 | 0.118 | 0.063 | 0.196 |

### media-grid-fling, fling: 4 runs, 1.704 ms per step from samples, 1.724 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 0.390 | 0.361 | 0.000 | 0.012 | 0.014 | 0.003 |
| GPUI Window::draw | 0.115 | 0.114 | 0.000 | 0.001 | 0.000 | 0.001 |
| wgpu poll | 0.107 | 0.022 | 0.030 | 0.026 | 0.000 | 0.030 |
| layout | 0.098 | 0.093 | 0.000 | 0.004 | 0.001 | 0.001 |
| wgpu encoding | 0.094 | 0.069 | 0.016 | 0.008 | 0.001 | 0.000 |
| renderer, rest | 0.093 | 0.060 | 0.006 | 0.002 | 0.001 | 0.024 |
| other | 0.084 | 0.005 | 0.001 | 0.041 | 0.032 | 0.005 |
| stage: Rust calls of the painter | 0.081 | 0.080 | 0.000 | 0.000 | 0.000 | 0.000 |
| submit | 0.078 | 0.030 | 0.010 | 0.005 | 0.000 | 0.034 |
| event loop and X11 | 0.075 | 0.049 | 0.001 | 0.004 | 0.000 | 0.021 |
| Swift, rest | 0.070 | 0.068 | 0.000 | 0.001 | 0.001 | 0.000 |
| frame meter | 0.068 | 0.007 | 0.013 | 0.001 | 0.000 | 0.047 |
| photos and glyphs into the atlas | 0.067 | 0.061 | 0.003 | 0.001 | 0.000 | 0.001 |
| tick | 0.059 | 0.054 | 0.000 | 0.001 | 0.001 | 0.002 |
| bench: pictures | 0.057 | 0.047 | 0.000 | 0.001 | 0.001 | 0.008 |
| Loom scene into GPUI | 0.045 | 0.044 | 0.000 | 0.000 | 0.000 | 0.000 |
| write instances | 0.036 | 0.017 | 0.002 | 0.001 | 0.000 | 0.016 |
| acquire | 0.025 | 0.010 | 0.012 | 0.002 | 0.001 | 0.000 |
| damage | 0.025 | 0.024 | 0.000 | 0.001 | 0.000 | 0.000 |
| Loom host in Rust | 0.025 | 0.022 | 0.000 | 0.003 | 0.000 | 0.000 |
| present | 0.011 | 0.010 | 0.001 | 0.000 | 0.000 | 0.000 |
| sum | 1.704 | 1.248 | 0.094 | 0.115 | 0.053 | 0.194 |

### media-grid-fling, gtk-4.20: 4 runs, 1.592 ms per step from samples, 1.623 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| GSK nodes to ops | 0.755 | 0.160 | 0.311 | 0.092 | 0.012 | 0.180 |
| scene of the program | 0.392 | 0.275 | 0.009 | 0.048 | 0.001 | 0.060 |
| present | 0.160 | 0.046 | 0.020 | 0.006 | 0.000 | 0.087 |
| photo into texture | 0.124 | 0.021 | 0.002 | 0.001 | 0.039 | 0.061 |
| frame meter | 0.070 | 0.012 | 0.019 | 0.002 | 0.000 | 0.036 |
| wait and clean | 0.046 | 0.002 | 0.020 | 0.024 | 0.000 | 0.000 |
| submit | 0.028 | 0.003 | 0.006 | 0.001 | 0.000 | 0.019 |
| acquire | 0.009 | 0.005 | 0.004 | 0.000 | 0.000 | 0.000 |
| other | 0.006 | 0.003 | 0.000 | 0.001 | 0.001 | 0.002 |
| GTK widgets and clock | 0.002 | 0.002 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 1.592 | 0.529 | 0.390 | 0.175 | 0.053 | 0.445 |

Only the 146 resting steps (`--steps 'i%45>10 and i%6'`):

### media-grid-fling, fling: 4 runs, 1.166 ms per step from samples, 1.724 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 0.190 | 0.174 | 0.000 | 0.006 | 0.008 | 0.002 |
| wgpu poll | 0.102 | 0.020 | 0.032 | 0.023 | 0.000 | 0.027 |
| GPUI Window::draw | 0.101 | 0.099 | 0.000 | 0.001 | 0.000 | 0.001 |
| submit | 0.089 | 0.033 | 0.010 | 0.005 | 0.000 | 0.041 |
| wgpu encoding | 0.088 | 0.062 | 0.016 | 0.009 | 0.001 | 0.000 |
| renderer, rest | 0.078 | 0.058 | 0.004 | 0.001 | 0.001 | 0.015 |
| event loop and X11 | 0.072 | 0.047 | 0.000 | 0.004 | 0.001 | 0.019 |
| frame meter | 0.064 | 0.005 | 0.012 | 0.001 | 0.000 | 0.046 |
| Swift, rest | 0.058 | 0.056 | 0.000 | 0.001 | 0.001 | 0.000 |
| stage: Rust calls of the painter | 0.055 | 0.055 | 0.000 | 0.000 | 0.000 | 0.000 |
| other | 0.052 | 0.003 | 0.001 | 0.035 | 0.011 | 0.002 |
| photos and glyphs into the atlas | 0.046 | 0.041 | 0.003 | 0.000 | 0.000 | 0.001 |
| layout | 0.037 | 0.035 | 0.000 | 0.001 | 0.000 | 0.000 |
| Loom scene into GPUI | 0.026 | 0.025 | 0.000 | 0.000 | 0.000 | 0.000 |
| acquire | 0.022 | 0.009 | 0.011 | 0.002 | 0.000 | 0.000 |
| Loom host in Rust | 0.022 | 0.019 | 0.000 | 0.003 | 0.000 | 0.000 |
| damage | 0.021 | 0.020 | 0.000 | 0.001 | 0.000 | 0.000 |
| bench: pictures | 0.018 | 0.010 | 0.000 | 0.000 | 0.001 | 0.008 |
| write instances | 0.010 | 0.008 | 0.000 | 0.000 | 0.000 | 0.001 |
| present | 0.009 | 0.008 | 0.001 | 0.000 | 0.000 | 0.000 |
| tick | 0.006 | 0.005 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 1.166 | 0.793 | 0.091 | 0.093 | 0.025 | 0.164 |

### media-grid-fling, gtk-4.20: 4 runs, 1.019 ms per step from samples, 1.623 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| GSK nodes to ops | 0.440 | 0.103 | 0.176 | 0.044 | 0.009 | 0.107 |
| scene of the program | 0.293 | 0.181 | 0.008 | 0.039 | 0.001 | 0.064 |
| present | 0.143 | 0.039 | 0.017 | 0.005 | 0.000 | 0.082 |
| frame meter | 0.067 | 0.011 | 0.019 | 0.002 | 0.000 | 0.035 |
| wait and clean | 0.032 | 0.001 | 0.015 | 0.016 | 0.000 | 0.000 |
| submit | 0.029 | 0.002 | 0.004 | 0.001 | 0.000 | 0.022 |
| acquire | 0.008 | 0.004 | 0.003 | 0.000 | 0.000 | 0.000 |
| other | 0.004 | 0.002 | 0.000 | 0.000 | 0.000 | 0.002 |
| photo into texture | 0.002 | 0.002 | 0.000 | 0.000 | 0.000 | 0.000 |
| GTK widgets and clock | 0.002 | 0.002 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 1.019 | 0.346 | 0.244 | 0.108 | 0.010 | 0.312 |

### search-typing, main: 3 runs, 3.023 ms per step from samples, 3.036 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 1.091 | 0.986 | 0.000 | 0.060 | 0.037 | 0.008 |
| layout | 0.283 | 0.259 | 0.000 | 0.017 | 0.004 | 0.002 |
| Loom scene into GPUI | 0.265 | 0.257 | 0.000 | 0.004 | 0.000 | 0.003 |
| photos and glyphs into the atlas | 0.235 | 0.216 | 0.003 | 0.009 | 0.004 | 0.003 |
| damage | 0.146 | 0.135 | 0.000 | 0.004 | 0.001 | 0.006 |
| renderer, rest | 0.127 | 0.076 | 0.010 | 0.010 | 0.008 | 0.023 |
| wgpu encoding | 0.120 | 0.064 | 0.017 | 0.034 | 0.005 | 0.000 |
| other | 0.105 | 0.006 | 0.000 | 0.064 | 0.029 | 0.005 |
| GPUI Window::draw | 0.098 | 0.097 | 0.000 | 0.001 | 0.001 | 0.000 |
| submit | 0.089 | 0.027 | 0.010 | 0.007 | 0.001 | 0.044 |
| Swift, rest | 0.075 | 0.073 | 0.000 | 0.001 | 0.000 | 0.001 |
| wgpu poll | 0.073 | 0.013 | 0.037 | 0.024 | 0.000 | 0.000 |
| event loop and X11 | 0.072 | 0.039 | 0.001 | 0.003 | 0.000 | 0.029 |
| frame meter | 0.056 | 0.008 | 0.010 | 0.001 | 0.000 | 0.037 |
| write instances | 0.046 | 0.016 | 0.003 | 0.002 | 0.002 | 0.024 |
| stage: Rust calls of the painter | 0.032 | 0.032 | 0.000 | 0.000 | 0.000 | 0.000 |
| tick | 0.030 | 0.028 | 0.000 | 0.000 | 0.000 | 0.001 |
| bench: pictures | 0.028 | 0.014 | 0.000 | 0.000 | 0.000 | 0.013 |
| Loom host in Rust | 0.025 | 0.016 | 0.000 | 0.008 | 0.001 | 0.000 |
| acquire | 0.019 | 0.009 | 0.009 | 0.001 | 0.000 | 0.000 |
| present | 0.008 | 0.007 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 3.023 | 2.381 | 0.099 | 0.251 | 0.094 | 0.199 |

### search-typing, search: 3 runs, 3.074 ms per step from samples, 3.087 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 0.952 | 0.869 | 0.000 | 0.050 | 0.028 | 0.005 |
| layout | 0.310 | 0.284 | 0.000 | 0.021 | 0.004 | 0.001 |
| Loom scene into GPUI | 0.287 | 0.284 | 0.000 | 0.000 | 0.000 | 0.003 |
| photos and glyphs into the atlas | 0.254 | 0.247 | 0.002 | 0.003 | 0.000 | 0.002 |
| other | 0.172 | 0.009 | 0.001 | 0.108 | 0.042 | 0.011 |
| damage | 0.137 | 0.131 | 0.000 | 0.001 | 0.000 | 0.006 |
| renderer, rest | 0.125 | 0.073 | 0.015 | 0.009 | 0.001 | 0.028 |
| wgpu encoding | 0.120 | 0.067 | 0.023 | 0.027 | 0.002 | 0.001 |
| GPUI Window::draw | 0.108 | 0.106 | 0.000 | 0.002 | 0.000 | 0.000 |
| submit | 0.095 | 0.027 | 0.010 | 0.008 | 0.001 | 0.049 |
| wgpu poll | 0.090 | 0.016 | 0.045 | 0.029 | 0.000 | 0.000 |
| event loop and X11 | 0.078 | 0.042 | 0.001 | 0.004 | 0.000 | 0.030 |
| Swift, rest | 0.073 | 0.069 | 0.000 | 0.002 | 0.001 | 0.001 |
| frame meter | 0.066 | 0.006 | 0.014 | 0.001 | 0.000 | 0.044 |
| write instances | 0.049 | 0.021 | 0.003 | 0.002 | 0.001 | 0.022 |
| stage: Rust calls of the painter | 0.039 | 0.038 | 0.000 | 0.000 | 0.000 | 0.000 |
| tick | 0.032 | 0.031 | 0.000 | 0.001 | 0.000 | 0.001 |
| bench: pictures | 0.028 | 0.017 | 0.000 | 0.000 | 0.001 | 0.011 |
| Loom host in Rust | 0.027 | 0.018 | 0.000 | 0.009 | 0.000 | 0.000 |
| acquire | 0.024 | 0.011 | 0.011 | 0.001 | 0.001 | 0.000 |
| present | 0.011 | 0.010 | 0.001 | 0.000 | 0.000 | 0.000 |
| sum | 3.074 | 2.376 | 0.125 | 0.277 | 0.081 | 0.215 |

### search-typing, gtk-4.20: 3 runs, 2.781 ms per step from samples, 2.798 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| GSK nodes to ops | 1.630 | 0.443 | 0.810 | 0.218 | 0.032 | 0.127 |
| scene of the program | 0.642 | 0.487 | 0.005 | 0.082 | 0.005 | 0.063 |
| photo into texture | 0.206 | 0.174 | 0.003 | 0.018 | 0.010 | 0.001 |
| present | 0.121 | 0.029 | 0.017 | 0.005 | 0.000 | 0.068 |
| wait and clean | 0.059 | 0.000 | 0.022 | 0.037 | 0.000 | 0.000 |
| frame meter | 0.055 | 0.007 | 0.014 | 0.002 | 0.000 | 0.031 |
| other | 0.030 | 0.019 | 0.000 | 0.002 | 0.008 | 0.001 |
| submit | 0.026 | 0.005 | 0.003 | 0.000 | 0.000 | 0.017 |
| acquire | 0.012 | 0.007 | 0.003 | 0.002 | 0.000 | 0.000 |
| GTK widgets and clock | 0.002 | 0.002 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 2.781 | 1.173 | 0.878 | 0.365 | 0.055 | 0.309 |


"GSK nodes to ops" of GTK holds the compiling of the shaders. "other" is malloc and copies whose callers could not be unwound.

### 3b. System calls of the main thread (strace in a run of its own, count per step; times are strace's and only waiting is large)
| scene | side | all | by name |
|---|---|---|---|
| media-grid-fling | main | 46.2 | clock_gettime 16.05 (0.406 ms), futex 11.35 (24.201 ms), epoll_ctl 4.23 (0.053 ms), read 2.14 (0.032 ms), recvmsg 1.97 (0.120 ms), timerfd_settime 1.97 (0.055 ms), epoll_pwait 1.97 (13.398 ms), munmap 1.61 (0.204 ms), mmap 1.61 (0.049 ms), getpid 1.44 (0.013 ms), getrusage 1.00 (0.004 ms), gettid 0.44 (0.002 ms) |
| media-grid-fling | fling | 46.9 | clock_gettime 16.05 (0.444 ms), futex 11.64 (23.465 ms), epoll_ctl 4.39 (0.069 ms), read 2.22 (0.036 ms), recvmsg 2.05 (0.108 ms), timerfd_settime 2.05 (0.079 ms), epoll_pwait 2.05 (13.893 ms), munmap 1.62 (0.220 ms), mmap 1.62 (0.174 ms), getpid 1.44 (0.029 ms), getrusage 1.00 (0.007 ms), gettid 0.44 (0.002 ms) |
| media-grid-fling | gtk-4.20 | 47.8 | futex 13.42 (78.097 ms), recvmsg 8.32 (0.073 ms), mmap 5.64 (0.158 ms), sysinfo 4.82 (0.182 ms), poll 3.89 (3.131 ms), munmap 3.69 (0.152 ms), writev 2.01 (0.034 ms), clock_gettime 2.00 (0.012 ms), ppoll 1.21 (1.329 ms), getpid 1.00 (0.004 ms), getrusage 1.00 (0.004 ms), ftruncate 0.40 (0.005 ms) |
| search-typing | main | 72.7 | clock_gettime 38.90 (2.968 ms), futex 10.85 (9.029 ms), epoll_ctl 4.49 (0.323 ms), mmap 3.42 (0.515 ms), munmap 3.40 (0.082 ms), read 2.27 (0.212 ms), recvmsg 2.25 (0.120 ms), timerfd_settime 2.25 (0.209 ms), epoll_pwait 2.25 (15.856 ms), getpid 1.00 (0.030 ms), getrusage 1.00 (0.047 ms), brk 0.39 (0.073 ms) |
| search-typing | search | 74.1 | clock_gettime 38.90 (0.702 ms), futex 11.12 (7.764 ms), epoll_ctl 4.88 (0.147 ms), mmap 3.42 (0.173 ms), munmap 3.40 (0.084 ms), read 2.46 (0.084 ms), recvmsg 2.44 (0.144 ms), timerfd_settime 2.44 (0.086 ms), epoll_pwait 2.44 (17.417 ms), getpid 1.00 (0.003 ms), getrusage 1.00 (0.012 ms), brk 0.39 (0.083 ms) |
| search-typing | gtk-4.20 | 75.4 | sysinfo 17.15 (1.059 ms), access 14.72 (0.738 ms), futex 8.32 (37.581 ms), recvmsg 8.12 (0.171 ms), mmap 7.61 (0.358 ms), munmap 7.55 (0.278 ms), poll 3.91 (1.311 ms), clock_gettime 2.00 (0.035 ms), writev 2.00 (0.127 ms), ppoll 1.05 (2.764 ms), getpid 1.00 (0.006 ms), getrusage 1.00 (0.044 ms) |

LoomDesktop makes 14 (fling) and 37 (search) `clock_gettime` calls into the kernel per step beside the two of the frame meter: the stopwatch of the bench, `StageTimes.swift:109` (thread time at every change of stage). About 0.015 and 0.02 ms per step. Belongs to the bench.

## 2. First table: main and the three candidates against GTK 4.20 (17:03 to 17:09 UTC)

`scripts/candidates.sh`, 5 rounds in turns, cores 2 and 3, nothing else running. "loom" = main bed25979, "candidate" = 5713b46a in the fling, c888aafc in the zoom, e31b8079 in the search. Raw: data/candidates. All ratios are the median of the ratios of one round (least to greatest), so they can differ a little from the quotient of the two medians.

| scene | condition | candidate / GTK | |
|---|---|---|---|
| media-grid-zoom | main thread mean | 1.92 | not met |
| media-grid-zoom | all threads mean | 1.21 | not met |
| media-grid-zoom | all threads p99 | 1.21 | not met |
| media-grid-zoom | peak memory | 0.87 | met |
| media-grid-fling | main thread mean | 1.18 | not met |
| media-grid-fling | all threads mean | 0.30 | met |
| media-grid-fling | all threads p99 | 0.28 | met |
| media-grid-fling | peak memory | 0.77 | met |
| search-typing | main thread mean | 1.16 | not met |
| search-typing | all threads mean | 0.91 | met |
| search-typing | all threads p99 | 0.62 | met |
| search-typing | peak memory | 0.88 | met |

- This machine is faster than the one of verify-gtk and gives other ratios: fling 1.18 here, 1.40 there (17a7a1e3), search 1.16 and 1.31. Only ratios of one session may be compared.
- In the fling the peak memory of the candidate is 9 MB above main in the median, but single plays of main reached 284 MB too (loom 1, 284 MB). In the search it is 10 MB above (that package stands on a newer main, the cause was not looked for).
- In search round 1 GTK compiled or drew more than in the others (21.99 against 10.3 to 10.7 ms in all threads), so the least ratios of that scene come from that round.

| scene | value | candidate | loom | candidate / loom | gtk-4.20 | candidate / gtk-4.20 |
|---|---|---|---|---|---|---|
| media-grid-fling | main thread, median | 1.03 | 1.46 | 0.68 (0.66 to 0.74) | 0.64 | 1.59 (1.56 to 1.65) |
| media-grid-fling | main thread, mean | 1.42 | 1.77 | 0.76 (0.74 to 0.87) | 1.20 | 1.18 (1.11 to 1.28) |
| media-grid-fling | main thread, p95 | 2.96 | 3.20 | 0.87 (0.82 to 1.05) | 2.23 | 1.33 (1.20 to 1.41) |
| media-grid-fling | main thread, p99 | 3.46 | 4.00 | 0.90 (0.86 to 0.95) | 19.96 | 0.17 (0.16 to 0.19) |
| media-grid-fling | all threads but the driver's, mean | 3.35 | 3.59 | 0.90 (0.88 to 0.94) | 1.76 | 1.91 (1.83 to 1.94) |
| media-grid-fling | all threads, mean | 23.52 | 24.51 | 0.93 (0.91 to 1.02) | 78.40 | 0.30 (0.29 to 0.32) |
| media-grid-fling | all threads, p99 | 64.54 | 65.83 | 0.98 (0.93 to 1.03) | 229.61 | 0.28 (0.27 to 0.30) |
| media-grid-fling | threads of the driver, mean | 20.17 | 20.91 | 0.94 (0.91 to 1.04) | 76.63 | 0.26 (0.25 to 0.28) |
| media-grid-fling | peak memory, MB | 283.57 | 274.30 | 1.03 (1.00 to 1.04) | 369.39 | 0.77 (0.77 to 0.77) |
| media-grid-zoom | main thread, median | 1.12 | 3.08 | 0.37 (0.33 to 0.38) | 0.58 | 1.89 (1.68 to 2.03) |
| media-grid-zoom | main thread, mean | 1.56 | 3.26 | 0.49 (0.46 to 0.51) | 0.82 | 1.92 (1.65 to 1.99) |
| media-grid-zoom | main thread, p95 | 4.35 | 5.18 | 0.84 (0.78 to 0.94) | 1.69 | 2.74 (2.15 to 2.97) |
| media-grid-zoom | main thread, p99 | 9.25 | 8.48 | 1.08 (1.00 to 1.18) | 5.34 | 1.82 (1.39 to 1.84) |
| media-grid-zoom | all threads but the driver's, mean | 4.45 | 6.14 | 0.74 (0.70 to 0.76) | 1.64 | 2.77 (2.53 to 2.82) |
| media-grid-zoom | all threads, mean | 46.98 | 48.80 | 0.98 (0.94 to 0.99) | 39.31 | 1.21 (1.12 to 1.23) |
| media-grid-zoom | all threads, p99 | 78.27 | 78.56 | 1.01 (0.89 to 1.05) | 64.34 | 1.21 (0.99 to 1.24) |
| media-grid-zoom | threads of the driver, mean | 42.53 | 42.65 | 1.01 (0.97 to 1.02) | 37.67 | 1.14 (1.06 to 1.16) |
| media-grid-zoom | peak memory, MB | 326.61 | 325.31 | 1.00 (0.99 to 1.01) | 374.72 | 0.87 (0.86 to 0.87) |
| search-typing | main thread, median | 2.04 | 2.21 | 0.93 (0.91 to 0.99) | 1.31 | 1.56 (1.55 to 1.63) |
| search-typing | main thread, mean | 2.59 | 2.75 | 0.94 (0.91 to 0.98) | 2.25 | 1.16 (1.12 to 1.20) |
| search-typing | main thread, p95 | 7.17 | 7.22 | 0.99 (0.91 to 1.09) | 4.19 | 1.76 (1.47 to 1.96) |
| search-typing | main thread, p99 | 10.60 | 10.80 | 0.98 (0.90 to 1.15) | 23.01 | 0.46 (0.41 to 0.58) |
| search-typing | all threads but the driver's, mean | 2.60 | 2.75 | 0.94 (0.91 to 0.98) | 2.25 | 1.16 (1.13 to 1.20) |
| search-typing | all threads, mean | 9.72 | 9.90 | 0.99 (0.96 to 1.05) | 10.63 | 0.91 (0.47 to 0.94) |
| search-typing | all threads, p99 | 22.84 | 22.77 | 0.96 (0.94 to 1.09) | 35.82 | 0.62 (0.26 to 0.66) |
| search-typing | threads of the driver, mean | 7.13 | 7.14 | 1.00 (0.98 to 1.08) | 8.37 | 0.85 (0.39 to 0.88) |
| search-typing | peak memory, MB | 210.48 | 200.22 | 1.05 (1.05 to 1.08) | 239.27 | 0.88 (0.87 to 0.88) |

### 3a. User and system time, page faults, switches (same runs)
| scene | side | thread clock, ms | user, ms | system, ms | minor faults | major faults | voluntary switches | involuntary switches |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | loom | 1.77 | 1.63 | 0.16 | 2.15 | 0.00 | 3.82 | 0.12 |
| media-grid-fling | candidate | 1.42 | 1.31 | 0.12 | 2.22 | 0.00 | 3.80 | 0.08 |
| media-grid-fling | gtk-4.20 | 1.20 | 0.90 | 0.27 | 50.56 | 0.00 | 5.50 | 0.13 |
| media-grid-zoom | loom | 3.26 | 3.00 | 0.22 | 28.41 | 0.00 | 3.67 | 0.29 |
| media-grid-zoom | candidate | 1.56 | 1.35 | 0.23 | 28.91 | 0.00 | 3.73 | 0.22 |
| media-grid-zoom | gtk-4.20 | 0.82 | 0.55 | 0.29 | 75.95 | 0.00 | 4.99 | 0.09 |
| search-typing | loom | 2.75 | 2.62 | 0.15 | 9.54 | 0.00 | 3.86 | 0.04 |
| search-typing | candidate | 2.59 | 2.48 | 0.14 | 9.60 | 0.00 | 3.88 | 0.03 |
| search-typing | gtk-4.20 | 2.25 | 1.99 | 0.25 | 21.57 | 0.00 | 5.28 | 0.10 |

**The kernel is not what LoomDesktop pays more for.** In every scene its system time, page faults and switches are below GTK's. User and system come from the tick of 250 Hz, only the sum over a run means something.

## 1. Packages (step 1)
| name | commit | state |
|---|---|---|
| main | bed2597945bfa048617b45770abc6ebe97177810 | built |
| zoom | c888aafcd2a53915c0917402905dae01c510a71e (check-wheel-10) | built |
| fling | 5713b46a506ca887e3b5cb6a28ebd86658359611 (check-fling-4) | built |
| search | e31b807997e363055fd453c5134d16b720ca207e (check-search-1, on 7b555569) | built |
| GTK | program of origin/native-linux-final 2de1abd5, GTK 4.20.1 and Mesa 25.2.8 of Ubuntu 25.10 | built, plays |

The search package stands on a newer main than bed25979, its difference to main also holds the commits between the two.
Changes to the setup of verify-gtk: the frame meter also writes getrusage(RUSAGE_THREAD) at every mark (scripts/meter.cpp), for every side. There are no hardware counters on this machine (`perf stat`: cycles, instructions, cache-misses not supported), so perf uses cpu-clock.
