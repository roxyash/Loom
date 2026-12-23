# LoomCompiler: read interpolated strings by bytes

## Key change

The lexer finds the end of `\(...)` by comparing bytes and copies the code between the brackets at once. The parser splits the string at its two markers by bytes instead of walking its characters.

## Reason

Every string with `\(...)` was walked twice by `Character`, with a string comparison for each candidate and an append for each letter. Opening a screen in LoomDesktop and `loomc` both run this code for the document and its modules.

## Screenshot/video result

Nothing visible changes. All 130 `.loom` files of the repository were compiled with both programs: 71 give the same bytes, and the other 59, mostly modules without a view and documents that need a host's modules, give the same errors. The text and JSON reports of `loomc check` over six folders are equal with fixed hashing. With random hashing the base also differs from itself in which of several errors it names.

## Testing

4 cores of an Intel Xeon at 2.1 GHz, Ubuntu 24.04, Swift 6.2.3 from the official Docker image, release build of `loomc`. Base commit 4023ab5. Instructions with Callgrind and fixed hashing. Time as the median of five ABBA blocks pinned to one core, with a compiler build running on the other cores, so the instructions are the steadier number.

| Measure | Before | After | Saved |
|---|---:|---:|---:|
| Finding the ends and parsing the parts of 4135 interpolations, instructions | 96.0 M | 58.6 M | 38.9 % |
| `loomc check` of the bench scenes, instructions | 758.3 M | 703.4 M | 7.2 % |
| The same, time | 104.2 ms | 100.6 ms | 3.4 % |
| `loomc check` of `Sources/LoomCompiler/Docs`, instructions | 124.8 M | 124.6 M | 0.1 % |
| `loomc check` of `Devkit/desktop/demo`, instructions | 44.8 M | 44.6 M | 0.5 % |
| `loomc check chat-fling-live.loom`, instructions | 60.8 M | 59.4 M | 2.3 % |

`swift test` of the root package, all targets, with the five pieces of this series together on f913af8: 7037 tests, 2 skipped, 0 failures. `scripts/unsafe-diff.sh` is clean. `InterpolationTests` covers nested and raw strings, comments, CRLF, joined emoji, combining letters, source positions and unfinished strings. It fails when a marker is copied into the text.

Not measured: macOS and Windows, LoomDesktop itself and its frames, and the private Telegram prelude, which is not in this repository.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no API change
- [x] Bench scenes and fixtures are not edited
- [x] The numbers above were measured, in Release
