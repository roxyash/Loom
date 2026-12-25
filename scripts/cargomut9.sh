. ~/kit/env.sh; cd $R/tree-trace/Devkit/gpui; export CARGO_TARGET_DIR=$R/target-test CARGO_PROFILE_DEV_DEBUG=0 CARGO_PROFILE_TEST_DEBUG=0 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
for m in none layer photos; do echo "== $m"; CARRY_MUT=$m cargo test --lib --locked --features capture stage::carry 2>&1 | grep -E '^test result|FAILED|panicked'; done; echo rc done
