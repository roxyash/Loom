# ctest.sh TREE [FILTER] : cargo test of the host library as the task names it
. ~/kit/env.sh; cd $R/$1/Devkit/gpui; export CARGO_TARGET_DIR=$R/target-test CARGO_PROFILE_DEV_DEBUG=0 CARGO_PROFILE_TEST_DEBUG=0 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
cargo test --lib --locked --features capture $2; echo rc $? $(date +%T)
