import re,os
os.chdir('/root/r/trace')
def load(f):
    d={}
    for l in open(f,errors='replace'):
        m=re.match(r"P (-?\d+) (\w+) (\d+) (\d+) x (\S+) y (\S+) w (\S+) target (\S+) (.*)",l)
        if m and int(m[1])>=2: d.setdefault(int(m[1]),{}).setdefault((m[2],round(float(m[5]))),(m[5],m[6],m[7],m[8][:8],m[9].strip()))
    return d
a,b=load('media-grid-zoom-no.log'),load('media-grid-zoom-yes.log')
for t in sorted(b):
    A,B=a.get(t,{}),b[t]; bad=[k for k in sorted(set(A)|set(B)) if A.get(k,())[:4]!=B.get(k,())[:4] or A.get(k,('',)*5)[4].split(' late')[0]!=B.get(k,('',)*5)[4].split(' late')[0].strip()]
    if bad: print(t,len(A),len(B),len(bad),[(k,A.get(k),B.get(k)) for k in bad[:3]])
