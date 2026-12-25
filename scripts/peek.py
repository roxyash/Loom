import json,glob,sys,re,collections,os
d=collections.defaultdict(list)
for f in sorted(glob.glob(os.path.expanduser("~/r/clock/media-grid-zoom-*.json"))):
    n=os.path.basename(f)[16:-5]; t=n.rsplit("-",1)
    try: d[t[0]].append(round(json.load(open(f))["processMs"]/260,2))
    except Exception: pass
for k in sys.argv[1:]: print(k,d[k])
