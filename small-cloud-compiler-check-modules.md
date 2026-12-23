# loomc check: parse a module shared by several screens once

## Key change

`loomc check` on a folder keeps one `ModuleParseCache` for the run, as `buildFolder` and the editor already do. The cache compares the path and the whole text of a module and is bounded by 16 modules and 512 KB. It ends with the check.

## Reason

A check of the bundled bench scenes parsed `kit.loom` again for each of them. Reading modules was 49 % of all instructions of that check.

## Screenshot/video result

Nothing visible changes. All 130 `.loom` files of the repository were compiled with both programs: 71 give the same bytes, and the other 59, mostly modules without a view and documents that need a host's modules, give the same errors. The text and JSON reports of `loomc check` over six folders are equal with fixed hashing. With random hashing the base also differs from itself in which of several errors it names.

## Testing

4 cores of an Intel Xeon at 2.1 GHz, Ubuntu 24.04, Swift 6.2.3 from the official Docker image, release build of `loomc`. Base commit 4023ab5. Instructions with Callgrind and fixed hashing. Time as the median of five ABBA blocks pinned to one core, with a compiler build running on the other cores, so the instructions are the steadier number.

| Measure | Before | After | Saved |
|---|---:|---:|---:|
| `loomc check` of the bench scenes (36 files), instructions | 758.3 M | 452.6 M | 40.3 % |
| The same, time | 105.2 ms | 68.2 ms | 35.2 % |
| `loomc check` of `Sources/LoomCompiler/Docs`, instructions | 124.8 M | 125.1 M | -0.2 % |
| `loomc check` of `Devkit/desktop/demo`, instructions | 44.8 M | 44.8 M | 0.0 % |
| `loomc check chat-fling-live.loom`, instructions | 60.8 M | 60.6 M | 0.4 % |

`swift test` of the root package, all targets, with the five pieces of this series together on f913af8: 7037 tests, 2 skipped, 0 failures. `scripts/unsafe-diff.sh` is clean. `testScreensOfAFolderSeeTheirOwnModules` covers equal module names in two folders and a module that changes between checks. It fails when the cache ignores the path and the text.

Not measured: macOS and Windows, LoomDesktop itself and its frames, and the private Telegram prelude, which is not in this repository. Only a check of several screens that share a module gains. The Docs folder has no such modules, and two runs of the base differ there by 0.1 %.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no API change
- [x] Bench scenes and fixtures are not edited
- [x] The numbers above were measured, in Release
