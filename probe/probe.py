import sys,os
from PIL import Image, ImageChops
d=sys.argv[1]
for n in sorted({int(f.split('-')[0]) for f in os.listdir(d) if f[0].isdigit() and f.endswith('.png')}):
    a={k:Image.open(f'{d}/{n}-{k}.png').convert('RGBA') for k in ('cr','cw','pr','pw') if os.path.exists(f'{d}/{n}-{k}.png')}
    r=[]
    for k in [k for k in ('cr','cw','pr') if k in a]:
        x=ImageChops.difference(a[k],a['pw']); b=x.convert('RGB').getbbox(); m=max(e[1] for e in x.getextrema()); c=sum(1 for p in x.getdata() if any(p)) if m else 0
        r.append(f'{k}: {c} px max {m} {b}')
    print(n,' | '.join(r))
