# raw.sh : frames.json and pair logs into the results folder
for d in ~/r/cg/*/; do t=$(basename $d); [ -e $d/frames.json ] && mkdir -p ~/v/raw/$t && cp $d/frames.json ~/v/raw/$t/; done; cp ~/r/log/pair-*.log ~/r/log/count*.log ~/v/logs/; :
