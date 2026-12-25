bash ~/kit/waitlog.sh ~/r/log/root.log '^rc' 1200 | cut -c1-300
grep -q '^rc 0' ~/r/log/root.log && bash ~/kit/suite.sh ~/r/tree-root root 3; date +%T
