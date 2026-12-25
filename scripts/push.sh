# push.sh MESSAGE : raw numbers, logs and scripts to verify-tap
. ~/kit/env.sh; cd ~/out; mkdir -p logs/app logs/tests scripts
for f in $R/cg/*/frames.json; do [ -e $f ] && cp $f logs/app/frames-$(basename $(dirname $f)).json; done
cp $R/shots/media-grid-zoom/*.sums $R/log/count-*.log $R/log/pair-*.log logs/app/ 2>/dev/null; cp $R/log/tests.log $R/log/rust-*.log $R/log/cargo-all.log $R/log/ct-tap.log logs/tests/ 2>/dev/null
cp ~/kit/{objects,tap1,tap3,all,switch,tests,push}.sh ~/kit/{table,split,muttap}.py ~/kit/tools/reap.py scripts/; git add -A; git commit -qm "$1"; git push origin verify-tap 2>&1 | tail -1; du -sh .git/ . 2>/dev/null | tail -1
