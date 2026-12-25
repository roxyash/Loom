#!/bin/bash
# push.sh MESSAGE : commit all of the results and push them to verify-proof
cd ~/verify; mkdir -p scripts; cp ~/kit/{env,hostlib,dbuild,ctest,push}.sh scripts/; for f in ~/kit/proof-*; do [ -e $f ] && cp $f scripts/; done
git add -A; git -c user.name=roxyash -c user.email=47809943+roxyash@users.noreply.github.com commit -q -m "$1" && git push -q origin HEAD:refs/heads/verify-proof 2>&1; git log -1 --format=%h
