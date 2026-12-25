# tests.sh : the two new tests on check-wheel-30 with and without e952b2bc (one build with a switch), then all of cargo test and SceneCarryTests with the code as it is
. ~/kit/env.sh; export VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); bash ~/kit/plain.sh tree-test > $R/log/plain-test.log 2>&1; mkdir -p $R/lib-plain; cp $R/lib-tree-test/libloom_gpui.so $R/lib-plain/
bash ~/kit/dbg.sh tap > $R/log/dbg-tap.log 2>&1; tail -n1 $R/log/dbg-tap.log
for m in none await; do echo "== swift $m"; CARRY_MUT=$m bash ~/kit/carrytests.sh tap-$m $R/bundle-tap $R/lib-plain SceneCarryTests 1 testThePhotosOfAPressedTileThatArriveWhileItFadesAreShown; grep -h '^C moved' $R/carrytests/tap-$m/*.log; done
cd $R/tree-test/Devkit/gpui; export CARGO_TARGET_DIR=$R/target-test CARGO_PROFILE_DEV_DEBUG=0 CARGO_PROFILE_TEST_DEBUG=0
for m in none await; do echo "== rust $m"; CARRY_MUT=$m cargo test --lib --locked --features capture a_photo_that_is_missing_in_a_part_in_place_is_awaited > $R/log/rust-$m.log 2>&1; grep -E '^test |panicked|error' $R/log/rust-$m.log; done; echo first done
cargo test --lib --locked --features capture > $R/log/cargo-all.log 2>&1; grep -E '^test result|FAILED' $R/log/cargo-all.log
bash ~/kit/carrytests.sh tap-all $R/bundle-tap $R/lib-plain SceneCarryTests 3 > $R/log/ct-tap.log 2>&1; echo rc done
