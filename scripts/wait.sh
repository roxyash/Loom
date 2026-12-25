# wait.sh FILE PATTERN SECONDS
for ((i=0;i<$3;i++)); do grep -qE "$2" $1 && break; sleep 1; done; tail -4 $1
