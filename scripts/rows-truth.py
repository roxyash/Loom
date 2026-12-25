"""rows-truth.py DIR : pr (rows reused) and pw (all rows painted) against the top of the same run in a window 1000 high, without the scroll bar at the right"""
import sys, os
from PIL import Image, ImageChops
d = sys.argv[1]
def count(a, b):
    x = ImageChops.difference(a, b); return sum(1 for p in x.getdata() if max(p) > 2), x.getbbox()
for n in sorted({int(f.split('-')[0]) for f in os.listdir(d) if f[0].isdigit()}):
    g = lambda k: Image.open(f'{d}/{n}-{k}.png').convert('RGB').crop((0, 0, 460, 640))
    r, w, t = g('pr'), g('pw'), g('tall')
    print(n, 'reused/painted', *count(r, w), '| reused/tall', *count(r, t), '| painted/tall', *count(w, t))
