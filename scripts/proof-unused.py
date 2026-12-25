"""proof-unused.py TREE BASE : names that the diff adds (functions, fields, constants, FFI) with the number of places outside their declaration, sources and tests apart"""
import re,subprocess,sys
t,b=sys.argv[1:3]
def git(*a): return subprocess.run(["git","-C",t,*a],capture_output=True,text=True).stdout
d=git("diff","-U0",b,"HEAD","--","Devkit/gpui/src","Devkit/desktop/Sources","Sources")
names=set()
in_test=False
for l in d.splitlines():
    if l.startswith("+++"): cur=l
    if not l.startswith("+") or l.startswith("+++"): continue
    for m in re.finditer(r"\b(?:func|fn|var|let|static|const|struct|enum|class|case|typealias)\s+(?:mut\s+)?([A-Za-z_]\w*)",l): names.add(m[1])
    m=re.match(r"\+\s+(?:pub(?:\(\w+\))?\s+)?(\w+):\s",l)
    if m: names.add(m[1])
files=[f for f in git("ls-files","Devkit/gpui/src","Devkit/desktop/Sources","Sources","Devkit/desktop/Tests").split("\n") if f.endswith((".rs",".swift",".h",".c"))]
src,tst=[],[]
for f in files:
    try: s=open(t+"/"+f).read()
    except Exception: continue
    if "/Tests/" in f: tst.append(s); continue
    if f.endswith(".rs"):
        k=re.search(r"\n#\[cfg\((?:all\()?test[^\n]*\n(?:pub )?mod \w+ \{",s)
        if k: tst.append(s[k.start():]); s=s[:k.start()]
    src.append(s)
import collections
def count(l):
    c=collections.Counter()
    for s in l: c.update(re.findall(r"[A-Za-z_]\w*",s))
    return c
S,T=count(src),count(tst)
for n in sorted(names):
    if S[n]<=2 and S[n]>0: print(f"{n:28} sources {S[n]} tests {T[n]}")
