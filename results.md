# KEY pixels: the drawing threads in media-grid-zoom, newest first

Base: check-mix-1 = cfdb4633 (zoom with boxes on main bed25979). Ubuntu 24.04 x86_64, 4 cores, Swift 6.2.3 from the Docker image swift:6.2.3-noble, Rust 1.100.0, lavapipe of Mesa 25.2.8-0ubuntu0.24.04.5.

- 17:27 UTC: the package of cfdb4633 is still building, since 17:18. The library is finished, the Swift program is not.

## 4. The worker that scales the photos

Both sides use the same filter: bilinear, four texels, weights of 8 bits, from an original of 512 x 512 (BenchPictures.swift `resized`, Gtk4/src/Pictures.cpp `scaled`). 48 photos in 11 sizes: 528 of 528 pictures have the same checksum on both sides (worker/sum-*). Ours does it in a slower way:

| one scaling, instructions | 512 to 126 | to 178 | to 298 |
|---|---|---|---|
| ours, BenchPictures.swift | 6.26 M | 12.37 M | 34.60 M |
| GTK program, Pictures.cpp | 1.45 M | 2.90 M | 8.10 M |
| ratio | 4.3 | 4.3 | 4.3 |
| proposal, worker/proposal.swift | 1.68 M | 3.35 M | 9.35 M |

Counted with callgrind outside the program (45 scalings minus 5, divided by 40), `swiftc -O -wmo` and `g++ -O3`, the build folder of both is release.
What ours does more: it fills the target with zeros through a `flatMap` over an array for each pixel (45 to 54 % of the time in a separate program), copies the whole original of 1 MB out of the mapped file before each scaling (4 to 17 %), and checks bounds and overflow for every byte. The GTK program reads the mapped file and writes into a vector.

Proposal, not applied: read the mapped file in place and write into uninitialized memory. The pictures stay the same, 528 of 528 checksums. It is code of the bench and it uses unsafe buffers, so it is for the owner of the bench to decide. The number of scalings per step is the open half of this point, see below when it is counted in the program.

