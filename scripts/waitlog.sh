end=$(( $(date +%s) + ${3:-900} )); until grep -qE "$2" $1; do [ $(date +%s) -gt $end ] && break; sleep 2; done; tail -n 6 $1; date +%T
