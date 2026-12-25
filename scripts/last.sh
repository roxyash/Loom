bash ~/kit/waitlog.sh ~/r/log/package.log '^rc' 5400 | tail -2 | cut -c1-300
grep -q '^rc 0' ~/r/log/package.log && bash ~/kit/ci.sh
cd ~/r/tree-test && git apply ~/r/out/on-08f25ffb/000[67]*.patch && git diff --stat | cat
bash ~/kit/debug.sh > ~/r/log/debug5.log 2>&1; tail -n1 ~/r/log/debug5.log
bash ~/kit/suite.sh ~/r/tree-test/Devkit/desktop opt 1 '^LoomDesktopTests\.(AnimationTests|StopMotionTests)/'; date +%T
