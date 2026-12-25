# rows-two.sh : bundle of the new test without the repair (bundle-old), then with it (bundle-new)
. ~/kit/env.sh; cd $R/tree-fix; f=Devkit/desktop/Sources/LoomDesktop/Painter.swift; cp $f $R/Painter.fixed
save() { mkdir -p $R/bundle-$1; rm -rf $R/bundle-$1/*; cp -r $R/tree-fix/Devkit/desktop/.build/debug/*.xctest $R/tree-fix/Devkit/desktop/.build/debug/*.resources $R/bundle-$1/; }
git checkout -q $f && bash ~/kit/debug.sh fix $R/lib-main | grep -q 'Build complete' && save old; cp $R/Painter.fixed $f; touch $f
bash ~/kit/debug.sh fix $R/lib-main | grep -q 'Build complete' && save new
