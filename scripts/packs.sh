. ~/kit/env.sh; cd /home/user/Loom
for x in "$@"; do s=$(date +%s); bash ~/kit/tools/prepare.sh ${x%%:*} ${x##*:} > $R/log/prepare-${x##*:}.log 2>&1; echo "${x##*:} rc $? $(( $(date +%s)-s )) s"; done
