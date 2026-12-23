#!/usr/bin/env python3
import pathlib
import struct
import sys

RELA, RELASZ, RELRSZ, RELATIVE = 7, 8, 35, {62: 8, 183: 1027}
LOAD, DYNAMIC = 1, 2


def relocations(path):
    data = path.read_bytes()
    machine, start, size, count = struct.unpack_from("<H", data, 18)[0], struct.unpack_from("<Q", data, 32)[0], *struct.unpack_from("<HH", data, 54)
    segments = [struct.unpack_from("<IIQQQQ", data, start + index * size) for index in range(count)]
    offset, length = next((offset, length) for kind, _, offset, _, _, length in segments if kind == DYNAMIC)
    entries = dict(struct.unpack_from("<QQ", data, at) for at in range(offset, offset + length, 16))
    address = entries.get(RELA, 0)
    table = next((offset + address - base for kind, _, offset, base, _, length in segments if kind == LOAD and base <= address < base + length), 0)
    kinds = [struct.unpack_from("<Q", data, at + 8)[0] & 0xFFFFFFFF for at in range(table, table + entries.get(RELASZ, 0), 24)]
    return kinds.count(RELATIVE[machine]), entries.get(RELRSZ, 0)


failed = False
for name in ["LoomDesktop", "libloom_gpui.so"]:
    loose, packed = relocations(pathlib.Path(sys.argv[1]) / name)
    print(f"{name}: {loose} loose relative relocations, {packed} bytes of packed ones")
    failed |= loose > 0 or packed == 0
sys.exit(failed)
