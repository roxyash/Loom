import sys; p=sys.argv[1]; s=open(p).read()
a="        let size = CGSize(width: 240, height: 320), photo = loom_image_create()\n"; assert s.count(a)==1
s=s.replace(a,"        prepareDesktopText()\n"+a)
b="            prepareDesktopText()\n            DesktopStage.install()\n"; assert s.count(b)==1
s=s.replace(b,"            DesktopStage.install()\n"); open(p,"w").write(s)
