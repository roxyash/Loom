# proof: results, newest first

Machine: Ubuntu 24.04 x86_64, 4 cores, 15 GB. Swift 6.2.3 from the Docker image swift:6.2.3-noble (/usr copied to /opt/swift, swift.org is blocked here), Rust 1.100.0.
Tested: check-base-4 7f906ed7 and check-base-5 b9c2e0cc (one number in a test differs), against main 5985f907.

## 1. Compile
- **check-base-4 7f906ed7 does not compile, the tests of LoomDesktop: SceneCarryTests.swift:927, `missing argument for parameter #6 in call`** (and `cannot convert value of type '(Int, Stage) -> Void' to expected argument type 'String'`). testThePhotosOfAPressedTileThatArriveWhileItFadesAreShown of 7f906ed7 hands its film over as an argument, not as a closure behind the call, so the name of the case has to be there. Smallest fix, one word: branches **check-proof-1** (on check-base-4) and **check-proof-2** (the same commit on check-base-5 b9c2e0cc, which has the same error). Everything below runs with it. The sources of the library and of LoomDesktop compile without a fix.
- With it library and all tests compile, debug.
- **SceneCarryTests, every step, each in its own process, sources of 7f906ed7: 48 tests, no picture differs, 47 pass.** The one that fails is the known number: blur(40) moves 3 steps, 4 are wanted, check-base-5 wants 3. `scripts/proof-tests.sh plain plain0 proof 4 none all`, logs/scenecarry-base-4.txt. Moved steps of each case follow from a second run.
- `cargo test --lib --locked --features capture`: **936 passed, 0 failed, 18 ignored**.
