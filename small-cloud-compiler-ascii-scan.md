# LoomCompiler: scan a source for non-ASCII bytes in one vectorized pass

## Key change

The lexer copies the bytes of a source once and looks through the copy with a loop the compiler vectorizes. It counts the special bytes only if there are any.

## Reason

The lexer asks every source first if it is plain ASCII. Reading `String.utf8` byte by byte took 24 instructions a byte. Opening a screen in LoomDesktop and `loomc` both run this for the document, each module, each parsed part of the prelude and each interpolation. The time saved is within the noise of this machine.

## Screenshot/video result

Nothing visible changes. All 130 `.loom` files of the repository were compiled with both programs: 71 give the same bytes, and the other 59, mostly modules without a view and documents that need a host's modules, give the same errors. The text and JSON reports of `loomc check` over six folders are equal with fixed hashing. With random hashing the base also differs from itself in which of several errors it names.

## Testing

4 cores of an Intel Xeon at 2.1 GHz, Ubuntu 24.04, Swift 6.2.3 from the official Docker image, release build of `loomc`. Base commit 4023ab5. Instructions with Callgrind and fixed hashing. Time as the median of five ABBA blocks pinned to one core, with a compiler build running on the other cores, so the instructions are the steadier number.

| Measure | Before | After | Saved |
|---|---:|---:|---:|
| Setting up 4207 sources of a check of the bench scenes, instructions | 30.3 M | 4.7 M | 84.3 % |
| `loomc check` of the bench scenes, instructions | 758.3 M | 732.8 M | 3.4 % |
| The same, time | 104.9 ms | 103.5 ms | 1.3 % |
| `loomc check` of `Sources/LoomCompiler/Docs`, instructions | 124.8 M | 123.8 M | 0.8 % |
| `loomc check` of `Devkit/desktop/demo`, instructions | 44.8 M | 44.5 M | 0.6 % |
| `loomc check chat-fling-live.loom`, instructions | 60.8 M | 60.1 M | 1.2 % |

`swift test` of the root package, all targets, with the five pieces of this series together on f913af8: 7037 tests, 2 skipped, 0 failures. `scripts/unsafe-diff.sh` is clean. `LexerSourceTests` covers 0 to 400 letters outside ASCII and line ends of two bytes in short and long sources, with token places. It fails when the loop does not see bytes above 127.

Not measured: macOS and Windows, LoomDesktop itself and its frames, and the private Telegram prelude, which is not in this repository.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no API change
- [x] Bench scenes and fixtures are not edited
- [x] The numbers above were measured, in Release
