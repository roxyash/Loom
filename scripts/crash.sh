# crash.sh : throwaway library of check-system-2 whose painter panics when the file $LOOM_CRASH exists
. ~/kit/env.sh; cd $R/tree-crash/Devkit/gpui; python3 - <<'P'
p='src/desktop/apart/room.rs'; s=open(p).read(); a="        self.swap();\n        let is_shown"; assert s.count(a)==1
open(p,'w').write(s.replace(a,"        assert!(!std::env::var(\"LOOM_CRASH\").is_ok_and(|path| std::path::Path::new(&path).exists()), \"asked to crash\");\n"+a))
P
export CARGO_TARGET_DIR=$R/target-rel CARGO_PROFILE_RELEASE_LTO=thin
so=$(cargo rustc --release --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2>$R/log/lib-crash.log | python3 ../desktop/package-library.py libloom_gpui.so)
rm -rf $R/pkg/crash; cp -a $R/pkg/sys $R/pkg/crash; cp $so/libloom_gpui.so $R/pkg/crash/; echo DONE
