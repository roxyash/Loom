# LoomDesktop: paint an undecorated line of text in one run instead of glyph by glyph

## Key change

`Block::paint` called `window.paint_glyph` once per glyph. Each call works out the content mask, the font's rendering mode and the color again. A line that is one plain segment (no underline or strike, one font size, scale 1, starts at x 0) now goes through GPUI's own `ShapedLine::paint`, which does that once per run of glyphs. The line keeps its shaped glyphs from Loom and only takes the colors from GPUI. It is kept in its segment for the last ink and opacity, so there is one per segment and it goes away with the block.

All other lines (ellipsis, decorations, zooming text, several bidi segments) and macOS keep the old path.

## Reason

In search-results-fling painting text was half of the work of a frame, most of it the setup of each glyph.

## Screenshot/video result

Nothing visible changes. A test paints Latin, Hebrew, emoji, spaced and three-colored lines both ways, with fractional positions, ink, opacity and a clip, and compares all pixels. The demo screens of LoomDesktop at scale 1 and 1.5 were compared on an earlier base (1a04105): 15 of 16 were the same bytes. The 16th is the scrolled glass demo, which also gives two different pictures from run to run without the change.

## Testing

| | |
|---|---|
| Machine | 4 virtual cores, Intel Xeon 2.30 GHz, Linux, Xvfb with lavapipe |
| Base commit measured | 578159c |
| Method | Callgrind of `LoomDesktop --bench NAME --frames 60`, release build, counting only layout and paint (`stage_frame` and `Scene::paint`), all frames of the process |

| Scene | Text painting before | after | saved | Whole counted frame saved |
|---|---|---|---|---|
| search-results-fling | 1,931,199 | 1,339,876 | 30.6 % | 15.0 % |
| nested-cards | 1,767,421 | 1,162,735 | 34.2 % | 13.4 % |
| chatlist-live | 1,213,065 | 812,668 | 33.0 % | 8.6 % |
| push-while-streaming | 2,031,275 | 1,438,537 | 29.2 % | 7.9 % |
| chat-selection | 1,529,650 | 1,198,133 | 21.7 % | 6.8 % |
| chatlist-folders | 2,704,055 | 2,250,838 | 16.8 % | 3.8 % |

Instructions per frame. chatlist-folders has only 42 frames, so building glyphs at the start weighs more there.

Time, micro timing in a temporary test that is not in the commit: 40 lines of about 50 glyphs, median of five ABBA blocks on one core, three runs. 3.54 to 2.37 µs per line for the first paint of a window and 2.98 to 1.75 µs for the second (33 % and 41 % less). This is not frame time. The process time of whole scenes was too noisy here to show a difference, because software rasterization is most of it.

Peak memory did not grow: 659 and 653 MB in search-results-fling, 613 and 608 MB in chatlist-live, one run each.

Not measured: Windows, Wayland, a real GPU.

`cargo test --release --locked --features capture` in `Devkit/gpui`: 503 passed, 5 ignored. `swift test` in `Devkit/desktop` with this library, together with the three Swift changes of this series: 2,024 passed. Both on 2ef072e.

## Confirmation

- No unsafe code, no comments, no new dependency, no API change, no bench or fixture edits.
- `scripts/unsafe-diff.sh` is clean.
