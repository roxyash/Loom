# LoomCompiler: read interpolated strings by bytes

## Key change

The lexer finds the end of `\(...)` by comparing bytes and copies the code between the brackets at once. The parser splits the string at its two markers by bytes instead of walking its characters.

## Reason

Every string with `\(...)` was walked twice by `Character`, with a string comparison for each candidate and an append for each letter. Opening a screen in LoomDesktop and `loomc` both run this code for the document and its modules.

## Screenshot/video result

Nothing visible changes. All 130 `.loom` files of the repository were compiled with both programs: 71 give the same bytes, and the other 59, mostly modules without a view and documents that need a host's modules, give the same errors. The text and JSON reports of `loomc check` over six folders are equal with fixed hashing. With random hashing the base also differs from itself in which of several errors it names.

## Testing

4 cores of an Intel Xeon at 2.1 GHz, Ubuntu 24.04, Swift 6.2.3 from the official Docker image, release build of `loomc`. Base commit 4023ab5. Instructions with Callgrind and fixed hashing. All programs were counted side by side in one environment. Time as the median of five ABBA blocks on one core of an idle machine.

| Measure | Before | After | Saved |
|---|---:|---:|---:|
| Finding the ends and parsing the parts of 4135 interpolations, instructions | 96.0 M | 58.6 M | 38.9 % |
| `loomc check` of the bench scenes, instructions | 770.0 M | 715.1 M | 7.1 % |
| The same, time | 103.7 ms | 99.6 ms | 3.9 % |
| `loomc check` of `Sources/LoomCompiler/Docs`, instructions | 136.2 M | 136.2 M | 0.0 % |
| `loomc check` of `Devkit/desktop/demo`, instructions | 56.6 M | 56.4 M | 0.4 % |
| `loomc check chat-fling-live.loom`, instructions | 72.5 M | 71.1 M | 1.9 % |

`swift test` of the root package, all targets, with the six pieces of this series together on 7c68730: 7079 tests, 2 skipped, 0 failures. `scripts/unsafe-diff.sh` is clean. `InterpolationTests` covers nested and raw strings, comments, CRLF, joined emoji, combining letters, source positions and unfinished strings. It fails when a marker is copied into the text.

Not measured: macOS and Windows, LoomDesktop itself and its frames, and the private Telegram prelude, which is not in this repository.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no API change
- [x] Bench scenes and fixtures are not edited
- [x] The numbers above were measured, in Release
