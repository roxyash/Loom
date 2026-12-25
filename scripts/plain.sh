# plain.sh COMMIT DIR : unmarked Rust library of COMMIT for the Swift suite, after libs.sh is done
. ~/kit/env.sh; until grep -q '^a03 ' ~/r/log/libs.log; do sleep 2; done
cd ~/r/tree-main; git checkout -q -f --detach $1; git clean -fdq Devkit/gpui/src; cd Devkit/gpui; f=capture; pkg-config --atleast-version=1.0 libpipewire-0.3 && f=$f,pipewire-camera
so=$(CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features $f --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/plain.log | python3 ../desktop/package-library.py libloom_gpui.so)
mkdir -p $2; cp $so/libloom_gpui.so $2/; echo "PLAIN $1 $(date +%T)"
