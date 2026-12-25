
### media-grid-fling, allw-on: 3 runs, 0.766 ms per step from samples, 0.777 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| Swift paint | 0.332 | 0.318 | 0.000 | 0.006 | 0.008 | 0.000 |
| layout | 0.094 | 0.089 | 0.000 | 0.004 | 0.001 | 0.001 |
| stage: Rust calls of the painter | 0.067 | 0.063 | 0.000 | 0.002 | 0.000 | 0.001 |
| Swift, rest | 0.061 | 0.059 | 0.000 | 0.001 | 0.001 | 0.000 |
| tick | 0.054 | 0.051 | 0.000 | 0.001 | 0.000 | 0.003 |
| event loop and X11 | 0.048 | 0.025 | 0.000 | 0.000 | 0.000 | 0.022 |
| other | 0.041 | 0.004 | 0.000 | 0.002 | 0.017 | 0.019 |
| bench: pictures | 0.031 | 0.026 | 0.000 | 0.001 | 0.000 | 0.005 |
| Loom host in Rust | 0.023 | 0.022 | 0.000 | 0.001 | 0.001 | 0.000 |
| photos and glyphs into the atlas | 0.009 | 0.009 | 0.000 | 0.000 | 0.000 | 0.000 |
| frame meter | 0.005 | 0.000 | 0.001 | 0.000 | 0.000 | 0.004 |
| sum | 0.766 | 0.666 | 0.001 | 0.017 | 0.027 | 0.055 |

### media-grid-fling, gtk-4.20: 3 runs, 1.207 ms per step from samples, 1.265 ms from the thread clock over all steps

| part | all | own | driver | malloc | copy | kernel |
|---|---|---|---|---|---|---|
| GSK nodes to ops | 0.760 | 0.274 | 0.261 | 0.029 | 0.001 | 0.195 |
| scene of the program | 0.387 | 0.267 | 0.017 | 0.013 | 0.000 | 0.090 |
| frame meter | 0.052 | 0.007 | 0.014 | 0.001 | 0.000 | 0.030 |
| other | 0.006 | 0.003 | 0.000 | 0.001 | 0.000 | 0.002 |
| GTK widgets and clock | 0.002 | 0.002 | 0.000 | 0.000 | 0.000 | 0.000 |
| submit | 0.001 | 0.000 | 0.001 | 0.000 | 0.000 | 0.000 |
| acquire | 0.000 | 0.000 | 0.000 | 0.000 | 0.000 | 0.000 |
| sum | 1.207 | 0.553 | 0.294 | 0.044 | 0.001 | 0.316 |
