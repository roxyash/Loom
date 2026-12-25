#!/usr/bin/env python3
"""worker.py PROPOSAL TARGET : puts Bitmap.resized, the static resized and Film.resized of worker/proposal.swift (verify-pixels) into BenchPictures.swift and lets the worker call Film.resized. Throwaway, for allw only"""
import sys
p = open(sys.argv[1]).read(); f = open(sys.argv[2]); t = f.read(); f.close()
def cut(s, a, b):
    i = s.index(a); return i, s.index(b, i)
i, j = cut(p, "        func resized(to target: Int)", "    struct Film {"); new = p[i:j]
i, j = cut(t, "        func resized(to target: Int)", "    struct Film {"); t = t[:i] + new + t[j:]
i, j = cut(p, "        func resized(_ index: Int, to target: Int)", "        subscript(_ index: Int)"); t = t.replace("        subscript(_ index: Int)", p[i:j] + "        subscript(_ index: Int)", 1)
old = "originals[number % Self.photos].resized(to: width)"; assert t.count(old) == 1
t = t.replace(old, "originals.resized(number % Self.photos, to: width)")
open(sys.argv[2], "w").write(t)
