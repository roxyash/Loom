#!/bin/bash
# push.sh MESSAGE : commit all of the results and push them to verify-proof, on top of what others put there
cd ~/verify; mkdir -p scripts; cp ~/kit/{env,hostlib,dbuild,ctest,push}.sh scripts/; for f in ~/kit/proof-*; do [ -e $f ] && cp $f scripts/; done
G="git -c user.name=roxyash -c user.email=47809943+roxyash@users.noreply.github.com -c commit.gpgsign=false"
git add -A; $G commit -q -m "$1"; git fetch -q origin verify-proof && $G rebase -q FETCH_HEAD && git push -q origin HEAD:refs/heads/verify-proof 2>/dev/null
[ "$(git ls-remote origin verify-proof | cut -f1)" = "$(git rev-parse HEAD)" ] && echo "pushed $(git log -1 --format=%h)" || echo "NOT PUSHED"
git diff --name-only ORIG_HEAD HEAD 2>/dev/null | grep READ-FIRST
