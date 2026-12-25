# push.sh SUBJECT : scripts and results to verify-thread
cd ~/v; mkdir -p scripts tools logs; cp ~/kit/*.sh ~/kit/*.py scripts/ 2>/dev/null; cp ~/kit/tools/* tools/; git add -A
A="roxyash"; M="47809943+roxyash@users.noreply.github.com"
git -c user.name=$A -c user.email=$M commit -q -m "$1"; for i in 1 2 3 4; do git push -q -u origin verify-thread && break; sleep $((i*3)); done; git log --format='%h %an %s' -1
