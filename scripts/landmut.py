import subprocess, os
h=os.path.expanduser; v=h('~/r/tree-var/Devkit/desktop/'); p=v+'Sources/LoomDesktop/Animations.swift'
s=open(p).read()
M=[('none','',''),('lands guard',', !motion.lands else {',' else {'),('left in land','    func land(_ e: Element) {\n        left[ObjectIdentifier(e)] = nil\n','    func land(_ e: Element) {\n')]
for n,a,b in M:
    if a: assert s.count(a)==1,n
    open(p,'w').write(s.replace(a,b) if a else s)
    try: print('=== without',n,'\n'+subprocess.run(['bash',h('~/kit/var.sh'),'mut','LoomDesktopTests.StopMotionTests'],capture_output=True,text=True).stdout,flush=True)
    finally: open(p,'w').write(s)
