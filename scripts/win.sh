# win.sh TREE OUT ARGS... : cargo check of Devkit/gpui for Windows, types only, no SDK
. ~/kit/env.sh; cd $1/Devkit/gpui; o=$2; shift 2
export RC_x86_64_pc_windows_msvc=/usr/bin/llvm-rc-18 CC_x86_64_pc_windows_msvc=/usr/bin/clang-cl-18 CXX_x86_64_pc_windows_msvc=/usr/bin/clang-cl-18 AR_x86_64_pc_windows_msvc=/usr/bin/llvm-lib-18 CARGO_TARGET_DIR=$R/target-win
cargo check --locked --lib --target x86_64-pc-windows-msvc "$@" > $R/log/$o.log 2>&1; echo "DONE rc $?" >> $R/log/$o.log
