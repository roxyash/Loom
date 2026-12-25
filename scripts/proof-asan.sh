# proof-asan.sh TREE FILTER... : the Rust tests under the address sanitizer of the pinned toolchain (its runtime comes with it, RUSTC_BOOTSTRAP opens the flag)
. ~/kit/env.sh; cd $R/$1/Devkit/gpui; shift; export CARGO_TARGET_DIR=$R/target-asan CARGO_PROFILE_DEV_DEBUG=1 CARGO_PROFILE_TEST_DEBUG=1 RUSTC_BOOTSTRAP=1 RUSTFLAGS=-Zsanitizer=address ASAN_OPTIONS=detect_leaks=0:detect_stack_use_after_return=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
cargo test --lib --locked --features capture --target x86_64-unknown-linux-gnu -- "$@"; echo rc $? $(date +%T)
