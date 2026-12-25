# sweep.sh : check-ready-sweep: the Rust tests, then the marked library in tree-b
. ~/kit/env.sh; cd ~/r/tree-test; git checkout -q --detach check-ready-sweep; cd Devkit/gpui; nice -n 19 cargo test --locked --lib --features capture --no-run > ~/r/log/rt-sweep.log 2>&1; echo rc $?
cp $(grep -oE 'target/debug/[^)]*' ~/r/log/rt-sweep.log | tail -1) ~/r/rs-sweep-bin; nice -n 19 bash ~/kit/so.sh sweep=check-ready-sweep; echo SWEEPLIB $(date +%T)
