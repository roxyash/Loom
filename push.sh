#!/bin/bash
cd ~/verify; mkdir -p scripts; cp ~/kit/*.sh scripts/; mkdir -p tools; cp ~/kit/tools/* tools/; git add -A; git -c user.name=roxyash -c user.email=47809943+roxyash@users.noreply.github.com commit -q -m "$1"; for i in 1 2 3 4; do git pull -q --rebase origin verify-all; git push -q origin HEAD:refs/heads/verify-all && break; sleep $((2**i)); done; git log -1 --format=%h
