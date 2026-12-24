# LoomDesktop: find a view's keyframe tracks by index instead of by name in every frame

## Key change

A view with keyframes kept its tracks in a dictionary by name and looked up 12 names in every frame, although it has one or two tracks. `KeyframeChannels` gives every property a fixed slot. The names are only used once, when the keyframes are read, and for a mask whose keyframes have ended.

## Reason

Each lookup hashes a string, and most of them find nothing. The rows of chatlist-live have about 24 such views in every frame.

## Screenshot/video result

Nothing visible changes. A new test gives each property its own track and checks that it moves only that property, and that every mask and stroke track of LoomCore has a slot. With two slots swapped on purpose, it and 20 other animation tests fail. The demo screens at scale 1 and 1.5 were the same bytes as before on an earlier base (1a04105), before keyframes were reworked in #2780 and #2802.

## Testing

| | |
|---|---|
| Machine | 4 virtual cores, Intel Xeon 2.30 GHz, Linux, Xvfb with lavapipe |
| Base commit measured | faedf98, this change alone |
| Method | Callgrind of `LoomDesktop --bench chatlist-live --frames 60`, release build, all frames |

| chatlist-live, instructions per frame | before | after | saved |
|---|---|---|---|
| Sampling keyframes (`play` and the samples of `move`) | 136,999 | 35,941 | 74 % |
| Main thread | 2,608,763 | 2,504,980 | 4.0 % |

Time was measured with the same change on 578159c, before keyframes were reworked, and not again: the median main thread time of a chatlist-live frame was 5.7 % lower (median of five ABBA blocks on one core, blocks 0.2 to 6.9 %, 1.667 to 1.572 ms). Scenes without keyframes don't run this code. Not measured on Windows and macOS.

`swift test` in `Devkit/desktop` on 812e2e4, together with the other two Swift changes of this series: 2,039 passed. It was not run through the whole suite alone. `Devkit/gpui` and `Sources` are not touched.

## Confirmation

- No unsafe code, no comments, no new dependency, no API change, no bench or fixture edits.
- `scripts/unsafe-diff.sh` is clean.
