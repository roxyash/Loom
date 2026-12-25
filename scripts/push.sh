cd ~/r/out; export GIT_AUTHOR_NAME=roxyash GIT_COMMITTER_NAME=roxyash GIT_AUTHOR_EMAIL=47809943+roxyash@users.noreply.github.com GIT_COMMITTER_EMAIL=47809943+roxyash@users.noreply.github.com
git add -A && git commit -qm "$1" && git push -q -u origin verify-final 2>&1 | tail -2; git log -1 --format='%h %an <%ae> %s'; git status -sb | head -1
