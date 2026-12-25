import glob,json,os,sys
for s in ("media-grid-zoom","sticker-grid-fling","chat-fling-live"):
    for d in sorted(glob.glob(os.path.expanduser(f"~/r/times/{s}/*/"))):
        v=[round(json.load(open(f))["peakMegabytes"],1) for f in sorted(glob.glob(d+"*.json"))]
        print(s,d.split("/")[-2].replace("LOOM_APART_TIMES_1",""),v)
