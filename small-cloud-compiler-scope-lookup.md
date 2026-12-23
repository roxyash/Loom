# LoomCompiler: look up names in scopes without hashing them at every level

## Key change

A scope keeps a 64 bit mark of the names bound in it. A lookup computes the mark of its name once, walks the parents in a loop and asks the dictionaries of a scope only if the mark matches. Names with letters outside ASCII match every mark, because Swift treats composed and decomposed letters as equal.

## Reason

A name was hashed again in the dictionaries of every enclosing scope, each read with a run-time exclusivity check. Most scopes do not bind the name. Opening a screen in LoomDesktop and `loomc` both run this code for every name in an expression.

## Screenshot/video result

Nothing visible changes. All 130 `.loom` files of the repository were compiled with both programs: 71 give the same bytes, and the other 59, mostly modules without a view and documents that need a host's modules, give the same errors. The text and JSON reports of `loomc check` over six folders are equal with fixed hashing. With random hashing the base also differs from itself in which of several errors it names.

## Testing

4 cores of an Intel Xeon at 2.1 GHz, Ubuntu 24.04, Swift 6.2.3 from the official Docker image, release build of `loomc`. Base commit 4023ab5. Instructions with Callgrind and fixed hashing. Time as the median of five ABBA blocks pinned to one core, with a compiler build running on the other cores, so the instructions are the steadier number.

| Measure | Before | After | Saved |
|---|---:|---:|---:|
| Lookups of names and parameters in a check of the bench scenes, instructions | 77.9 M | 30.1 M | 61.3 % |
| `loomc check` of the bench scenes, instructions | 758.3 M | 715.1 M | 5.7 % |
| The same, time | 103.8 ms | 102.0 ms | 1.7 % |
| `loomc check` of `Sources/LoomCompiler/Docs`, instructions | 124.8 M | 119.0 M | 4.7 % |
| `loomc check` of `Devkit/desktop/demo`, instructions | 44.8 M | 44.8 M | 0.0 % |
| `loomc check chat-fling-live.loom`, instructions | 60.8 M | 59.7 M | 1.8 % |

`swift test` of the root package, all targets, with the five pieces of this series together on f913af8: 7037 tests, 2 skipped, 0 failures. `scripts/unsafe-diff.sh` is clean. `CompilerScopeTests` covers shadowing over three levels with 308 names, equal letters written in two ways, rebinding and the locals of a caller. It fails when names outside ASCII get an ordinary mark.

Not measured: macOS and Windows, LoomDesktop itself and its frames, and the private Telegram prelude, which is not in this repository.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no API change
- [x] Bench scenes and fixtures are not edited
- [x] The numbers above were measured, in Release
