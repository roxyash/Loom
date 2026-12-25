#!/usr/bin/env python3
"""plusone.py IN OUT : raw profile, every counter one higher. Swift 6.2.3 stops with an assertion (ColdBlockInfo.cpp:265, a probability that is no number) at branches whose both sides never ran. The text form of llvm-profdata cannot be used, it takes a Swift name ($s...) for its own mark"""
import struct, sys
raw = bytearray(open(sys.argv[1], "rb").read()); h = struct.unpack_from("<16Q", raw); version = h[1] & 0xffffffff
assert version == 10 and h[13] == 0 and h[14] == 0, version
ids, data, before, counters, after, bits, bitpad, names = h[2:10]; record = 64; at = 16 * 8 + ids + data * record + before
end = at + counters * 8 + after + bits + bitpad + names
print("version", version, "functions", data, "counters", counters, "offset", at, "end of names", end, "file", len(raw)); assert 0 <= len(raw) - end < 4096 or "--force" in sys.argv
v = struct.unpack_from(f"<{counters}Q", raw, at); print("greatest", max(v), "never ran", sum(x == 0 for x in v))
struct.pack_into(f"<{counters}Q", raw, at, *[x + 1 for x in v]); open(sys.argv[2], "wb").write(raw)
