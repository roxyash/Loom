# mac.sh TREE OUT ARGS... : cargo check for macOS without Apple's SDK
. ~/kit/env.sh; cd $1/Devkit/gpui; o=$2; shift 2; export CARGO_TARGET_DIR=$R/target-mac
cargo check --locked --lib --target aarch64-apple-darwin "$@" > $R/log/$o.log 2>&1; echo "DONE rc $?" >> $R/log/$o.log
