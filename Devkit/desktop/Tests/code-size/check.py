#!/usr/bin/env python3
import pathlib
import struct
import sys

LIMIT = 23 << 20
LOAD, EXECUTABLE = 1, 1


def code_bytes(path):
    data = path.read_bytes()
    if data[:4] != b"\x7fELF":
        sys.exit("This check reads Linux libraries.")
    start = struct.unpack_from("<Q", data, 32)[0]
    size, count = struct.unpack_from("<HH", data, 54)
    segments = [struct.unpack_from("<IIQQQQQQ", data, start + index * size) for index in range(count)]
    return sum(segment[6] for segment in segments if segment[0] == LOAD and segment[1] & EXECUTABLE)


library = pathlib.Path(sys.argv[1]) / "libloom_gpui.so"
found = code_bytes(library)
print(f"{library.name} has {found / (1 << 20):.1f} MB of code")
if found > LIMIT:
    sys.exit(f"More than {LIMIT >> 20} MB: is the library built with link-time optimization?")
