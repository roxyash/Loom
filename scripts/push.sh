#!/bin/bash
# push.sh SUBJECT : commit and push the results
cd ~/v && git add -A && git commit -qm "$1" && git pull -q --rebase origin verify-cold; for n in 1 2 3 4; do git push -q -u origin verify-cold && break; sleep $((2 ** n)); done; git log --oneline -1
