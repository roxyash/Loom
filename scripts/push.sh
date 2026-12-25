#!/bin/bash
# push.sh MESSAGE : commit all results and push them to verify-rows, on top of what others put there
cd ~/verify; mkdir -p scripts; cp ~/kit/{env,push,rust,classes,debug}.sh ~/kit/rows-* scripts/ 2>/dev/null
G="git -c user.name=roxyash -c user.email=47809943+roxyash@users.noreply.github.com -c commit.gpgsign=false"
git add -A; $G commit -q -m "$1"; if git ls-remote --exit-code origin verify-rows >/dev/null; then git fetch -q origin verify-rows && $G rebase -q FETCH_HEAD; fi
git push -q origin HEAD:refs/heads/verify-rows; [ "$(git ls-remote origin verify-rows | cut -f1)" = "$(git rev-parse HEAD)" ] && echo "pushed $(git log -1 --format=%h)" || echo "NOT PUSHED"; ls READ-FIRST.md 2>/dev/null
