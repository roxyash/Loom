# LoomCompiler: compare cached sources in one vectorized pass on Linux and Windows

## Key change

`identicalSource` first compares the lengths, then the bytes of two arrays with a loop the compiler vectorizes. Texts of up to 16 bytes keep the old comparison, which is cheaper for them. It still tells apart equal letters written in two ways, which `==` of strings does not. macOS keeps its `NSString` comparison.

## Reason

Every document opened in LoomDesktop finds the parts of its prelude in a cache by comparing their whole text. `String.utf8.elementsEqual` took 69 instructions a byte, and with a prelude of 1.2 MB, the size of Telegram's, that was 80 % of compiling the second document.

## Screenshot/video result

Nothing visible changes.

## Testing

4 cores of an Intel Xeon at 2.1 GHz, Ubuntu 24.04, Swift 6.2.3 from the official Docker image, release builds of LoomDesktop and `loomc`. Base commit 4023ab5. Instructions with Callgrind and fixed hashing. All programs were counted side by side in one environment. Time as the median of five ABBA blocks on one core of an idle machine.

| Measure | Before | After | Saved |
|---|---:|---:|---:|
| Comparing the 41 parts of the prelude when a modal opens, instructions | 85.2 M | 3.0 M | 96.5 % |
| Compiling the modal, instructions | 106.6 M | 24.4 M | 77.1 % |
| `LoomDesktop demo/cards.loom --tap modal --shot`, whole process with software drawing, instructions | 1124.9 M | 1042.7 M | 7.3 % |
| The same, time | 191.5 ms | 185.2 ms | 3.3 % |
| The same without the modal, instructions | 731.7 M | 731.7 M | 0.0 % |
| `loomc check` of the bench scenes on top of small-cloud-compiler-check-modules, instructions | 464.5 M | 414.9 M | 10.7 % |
| The same, time | 67.2 ms | 64.3 ms | 4.4 % |

`swift test` of the root package, all targets, with the six pieces of this series together on 7c68730: 7079 tests, 2 skipped, 0 failures. `scripts/unsafe-diff.sh` is clean. `SourceIdentityTests` covers a difference at the start, middle and end, other lengths and equal letters written in two ways. It fails when only the last byte counts and when strings are compared with `==`. The pictures with and without the modal are the same files before and after.

Not measured: macOS and Windows, frames, and the private Telegram prelude, which is not in this repository. The prelude used here is generated: a core and 40 families of components, 1.2 MB. Keeping compiled child documents would also avoid this work, but only for a document that was opened before.

## Confirmation

- [x] No unsafe code, no comments in code, no new dependencies, no API change
- [x] Bench scenes and fixtures are not edited
- [x] The numbers above were measured, in Release
