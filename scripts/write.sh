#!/bin/bash
# write.sh : results.md from head.md, the table of twelve.py and tail.md
cd ~/v; { cat text/head.md; echo; python3 -I scripts/twelve.py data/table all-on allw-on all-off main; echo; cat text/tail.md; } > results.md
