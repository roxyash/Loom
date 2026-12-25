#!/bin/bash
# push.sh MESSAGE : commit all of the results and push them to verify-base
cd ~/verify; git add -A; git -c user.name=roxyash -c user.email=47809943+roxyash@users.noreply.github.com commit -q -m "$1" && git pull -q --rebase origin verify-base && git push -q origin HEAD:refs/heads/verify-base && git log -1 --format=%h
