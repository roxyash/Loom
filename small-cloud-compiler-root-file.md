# LoomCore: shorten the source path of a document's symbols once per file

## Key change

`LoomDebugSymbols.assignRootFile` remembers the last path it shortened, and rewrites the symbols of expressions in one pass over the dictionary instead of a lookup for each.

## Reason

The name of every component call and view place holds the path of its file. Each was cut again letter by letter, though neighbours nearly always come from the same file. `loomc check` runs this for every screen, and so do the developer and agent tools. LoomDesktop does not.

## Screenshot/video result

Nothing visible changes. All 130 `.loom` files of the repository were compiled with both programs: 71 give the same bytes, and the other 59, mostly modules without a view and documents that need a host's modules, give the same errors. The text and JSON reports of `loomc check` over six folders are equal with fixed hashing. With random hashing the base also differs from itself in which of several errors it names.

## Testing

4 cores of an Intel Xeon at 2.1 GHz, Ubuntu 24.04, Swift 6.2.3 from the official Docker image, release build of `loomc`. Base commit 4023ab5. Instructions with Callgrind and fixed hashing. All programs were counted side by side in one environment. Time as the median of five ABBA blocks on one core of an idle machine.

| Measure | Before | After | Saved |
|---|---:|---:|---:|
| `assignRootFile` in a check of the bench scenes, instructions | 26.7 M | 14.9 M | 44.1 % |
| `assignRootFile` in a check of `Sources/LoomCompiler/Docs`, instructions | 1.06 M | 0.29 M | 72.7 % |
| `loomc check` of the bench scenes, instructions | 770.0 M | 757.8 M | 1.6 % |
| The same, time | 106.4 ms | 106.8 ms | -0.4 % |
| `loomc check` of `Sources/LoomCompiler/Docs`, instructions | 136.2 M | 135.4 M | 0.6 % |
| `loomc check` of `Devkit/desktop/demo`, instructions | 56.6 M | 56.2 M | 0.7 % |
| `loomc check chat-fling-live.loom`, instructions | 72.5 M | 71.9 M | 0.8 % |

`swift test` of the root package, all targets, with the six pieces of this series together on 7c68730: 7079 tests, 2 skipped, 0 failures. `scripts/unsafe-diff.sh` is clean. `SymbolFileTests` covers paths in and outside the folders, files that alternate and symbols without a file. It fails when the remembered path is used for another file.

Not measured: macOS and Windows, and the developer tools that only exist on macOS. The gain is too small to see in the time of a whole check.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no API change
- [x] Bench scenes and fixtures are not edited
- [x] The numbers above were measured, in Release
