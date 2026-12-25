"""rows-split.py LOG : tiles that touch the window and fly while their rect is drawn at its final place (no draw-flight or cull line of the rect), for each way and step of the longest run"""
import re, sys
runs=[];cur=None
for l in open(sys.argv[1]):
    if l.startswith('STEP'):
        p=l.split(); t=float(p[-1])
        if cur is None or cur[0]!=p[2] or t<cur[1]: cur=[p[2],t,{}]; runs.append(cur)
        cur[1]=t; cur[2].setdefault(t,[])
    elif l.startswith('T ') and cur: cur[2][cur[1]].append(l)
for r in runs[-3:]:
    print('reuses', r[0], '(tall)' if r is runs[-1] else '')
    for t,ls in sorted(r[2].items()):
        tiles={}; rects=set(); model=set()
        for l in ls:
            p=l.split(); m=re.fullmatch(r'0\.0\.(\d+)\.0\.(0\.0\.)?',p[2])
            if not m: continue
            if m.group(2): rects.add(int(m.group(1))); continue
            top,bottom=float(re.search(r'top: ([-\d.e]+)',l)[1]),float(re.search(r'bottom: ([-\d.e]+)',l)[1])
            if p[1]=='draw-flight' and bottom>0 and top<320: tiles[int(m.group(1))]=(round(top),round(bottom))
            if p[1]=='draw-model' and bottom>0 and top<320: model.add(int(m.group(1)))
        if tiles: print(' ',t,'flying',len(tiles),'split',sorted(k for k in tiles if k not in rects),'at rest',sorted(model))
