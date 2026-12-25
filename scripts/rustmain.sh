# rustmain.sh : the Rust test binary of main b692297d, built in tree-test after the one of boxes, kept as ~/r/rs-main-bin
. ~/kit/env.sh; cd ~/r/tree-test; git checkout -q --detach b692297d; cd Devkit/gpui; nice -n 10 cargo test --locked --lib --features capture --no-run > ~/r/log/rt-main.log 2>&1; echo rc $?
cp $(grep -oE 'target/debug/[^)]*' ~/r/log/rt-main.log | tail -1) ~/r/rs-main-bin; cd ~/r/tree-test; git checkout -q check-ready-boxes; echo RUSTMAIN $(date +%T)
