# push.sh SUBJECT : scripts and results to verify-send 
cd ~/v; mkdir -p scripts tools logs; cp ~/kit/*.sh scripts/; cp ~/kit/*.py scripts/ 2>/dev/null; cp ~/kit/tools/* tools/; git add -A 
A="roxyash"; M="47809943+roxyash@users.noreply.github.com" 
git -c user.name=$A -c user.email=$M commit -q -m "$1"; for i in 1 2 3 4; do git push -q -u origin verify-send && break; git pull -q --rebase origin verify-send; sleep $((i*3)); done; git log --format='%h %an %s' -1 
git fetch -q origin verify-send; [ "$(git rev-parse HEAD)" = "$(git rev-parse FETCH_HEAD)" ] && echo PUSHED || echo NOT PUSHED
