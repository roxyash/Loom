bash ~/kit/waitlog.sh ~/r/log/rust.log '^PLAIN|^error' 1200
grep -q ^PLAIN ~/r/log/rust.log || exit 1
bash ~/kit/debug.sh > ~/r/log/debug2.log 2>&1; tail -n 2 ~/r/log/debug2.log | cut -c1-300
grep -q '^rc 0' ~/r/log/debug2.log || exit 1
bash ~/kit/suite.sh ~/r/tree-test/Devkit/desktop anim 1 '^LoomDesktopTests\.AnimationTests/'; date +%T
