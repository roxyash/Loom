#!/bin/bash
# push.sh SUBJECT : commit all of this folder and push it, rebased on what came from outside; says when READ-FIRST.md changed
cd ~/v; git add -A; git commit -q -m "$1"; old=$(git rev-parse -q --verify HEAD:READ-FIRST.md)
for i in 1 2 3 4; do
  if git ls-remote --exit-code origin refs/heads/verify-table > /dev/null; then git pull -q --rebase origin verify-table || exit 1; fi
  git push -q origin HEAD:refs/heads/verify-table && break; sleep $((2**i)); done
echo "local $(git rev-parse HEAD) remote $(git ls-remote origin refs/heads/verify-table | cut -c1-40)"
[ "$old" = "$(git rev-parse -q --verify HEAD:READ-FIRST.md)" ] || echo "READ-FIRST.md CHANGED"
