# again.sh N TEST : the same test N times
. ~/kit/env.sh; cd $R/tree-six/Devkit/desktop; export LD_LIBRARY_PATH=$R/tree-six/Devkit/gpui/target/release; b=$(ls -d .build/debug/*PackageTests.xctest | head -1)
f=0; for i in $(seq $1); do $b $2 > /tmp/again.log 2>&1 || { f=$((f+1)); grep "error:" /tmp/again.log | sed 's/.*error: //' | cut -c1-420; }; done; echo "$2: $f of $1 fail"
