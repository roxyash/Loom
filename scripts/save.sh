# save.sh SUBJECT : results.md, scripts and logs to verify-change
cd ~/out; cp ~/kit/*.sh ~/kit/*.py scripts/ 2>/dev/null; mkdir -p scripts/tools; cp ~/kit/tools/*.sh ~/kit/tools/*.py scripts/tools/
export GIT_AUTHOR_NAME=roxyash GIT_AUTHOR_EMAIL=47809943+roxyash@users.noreply.github.com GIT_COMMITTER_NAME=roxyash GIT_COMMITTER_EMAIL=47809943+roxyash@users.noreply.github.com
git add -A; git commit -q -m "$1"; for i in 1 2 3 4; do git fetch -q origin verify-change && git rebase -q FETCH_HEAD && git push -q origin HEAD:refs/heads/verify-change && break; sleep $((i*3)); done
[ "$(git rev-parse HEAD)" = "$(git ls-remote origin refs/heads/verify-change | cut -f1)" ] && echo "pushed $(git log -1 --format=%h)" || echo "NOT PUSHED"
