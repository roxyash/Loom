# lib.sh NAME : host library of tree-NAME, release, thin LTO, symbols kept
. ~/kit/env.sh; cd $R/tree-$1/Devkit/gpui; s=$SECONDS
CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so > $R/log/lib-$1.log 2>&1
echo "lib $1 rc $? $((SECONDS-s)) s"
