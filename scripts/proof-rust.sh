# proof-rust.sh : the Rust facts, each piece in and out (tree-mut), then the new window tests (tree-new)
. ~/kit/env.sh; until grep -q "^rc" $R/log/ctest.log; do sleep 1; done
for m in none gapphotos zooms noawait; do echo "== CARRY_MUT=$m"; CARRY_MUT=$m bash ~/kit/ctest.sh tree-mut desktop:: > $R/log/rust-$m.log 2>&1; grep -E "^test result|\.\.\. FAILED|panicked at|^error" $R/log/rust-$m.log; done
echo "== new"; bash ~/kit/ctest.sh tree-new desktop::window > $R/log/rust-new.log 2>&1; grep -E "^test result|\.\.\. FAILED|panicked at|^error|^  *(left|right)" -A3 $R/log/rust-new.log | head -40
