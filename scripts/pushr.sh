# pushr.sh SUBJECT : results, scripts and small logs to verify-system
cd ~/v; mkdir -p scripts tools logs; cp ~/kit/*.sh ~/kit/*.py scripts/ 2>/dev/null; rm -f scripts/push.sh; cp ~/kit/tools/* tools/; git add -A
git -c user.name=roxyash -c user.email=47809943+roxyash@users.noreply.github.com commit -q -m "$1"
for i in 1 2 3 4; do git push -q -u origin verify-system && break; sleep $((i*3)); done; git log --format='%h %an %s' -1
