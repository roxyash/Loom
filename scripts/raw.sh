# raw.sh : frames.json, threads.json and logs into the results folder
for d in ~/r/cg/*/; do t=$(basename $d); case $t in spoiled*) continue;; esac; [ -e $d/frames.json ] && mkdir -p ~/v/raw/$t && cp $d/frames.json ~/v/raw/$t/; done
for d in ~/r/total/*/; do t=$(basename $d); [ -e $d/threads.json ] && mkdir -p ~/v/raw-total/$t && cp $d/threads.json ~/v/raw-total/$t/; done; cp ~/r/log/pair-*.log ~/r/log/count*.log ~/r/log/total*.log ~/v/logs/ 2>/dev/null; :
