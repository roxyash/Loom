import glob, collections
from PIL import Image, ImageChops
for p in sorted(glob.glob("/tmp/turned/*-painted.png")):
    a, b = Image.open(p).convert("RGBA"), Image.open(p.replace("painted", "shown")).convert("RGBA")
    d = ImageChops.difference(a, b); px = [max(q) for q in d.get_flattened_data()]; n = [v for v in px if v]
    print(p.split("/")[-1][:-12], a.size, "pixels", len(n), "largest", max(n, default=0), "over 8:", sum(v > 8 for v in n), "box", d.convert("RGB").getbbox())
