#!/bin/bash
# candidate.sh rust|swift : the candidates of the three scenes, NAME = plain library and program with a section per function, NAME-best = library with the profile of main (six scenes) and program with the order of main. The libraries are built in tree2, because the names in a profile hold a hash of the path
export R=$HOME/r PATH=/opt/swift/usr/bin:$HOME/.cargo/bin:$PATH; say() { echo "$(date -u +%H:%M:%S) $*"; }; L=glibc-hwcaps/x86-64-v3
C="fling:5713b46a506ca887e3b5cb6a28ebd86658359611 zoom:c888aafcd2a53915c0917402905dae01c510a71e search:e31b807997e363055fd453c5134d16b720ca207e"
if [ $1 = rust ]; then for c in $C; do n=${c%%:*}; git -C $R/tree2 checkout -q -f --detach ${c#*:} || exit 1; mkdir -p $R/made/$n
  for v in plain profile; do f=; [ $v = profile ] && f="-Cprofile-use=$R/profile-rust/all.profdata"; say $n $v; cd $R/tree2/Devkit/gpui
    RUSTFLAGS="-C target-cpu=x86-64-v3 $f" CARGO_PROFILE_RELEASE_LTO=thin cargo rustc --release --locked --lib --crate-type cdylib --features capture --target x86_64-unknown-linux-gnu --target-dir $R/lib-c-$v -- -C link-arg=-Wl,-soname,libloom_gpui.so > $R/log/c-$n-$v.log 2>&1 || { say failed; tail -n 4 $R/log/c-$n-$v.log; exit 1; }
    mkdir -p $R/made/$n/$v; cp $R/lib-c-$v/x86_64-unknown-linux-gnu/release/libloom_gpui.so $R/made/$n/$v/; touch $R/made/$n/$v/ready; done; done; say done; exit; fi
one() { c=$1; n=${c%%:*}; t=$R/tree-$n; [ -d $t ] || git -C /home/user/Loom worktree add -q --detach $t ${c#*:}; until [ -e $R/made/$n/plain/ready ]; do sleep 3; done
  export LOOM_HOST_LIBRARY=$R/made/$n/plain; cd $t/Devkit/desktop; a=(-c release --static-swift-stdlib -Xlinker --no-export-dynamic -Xswiftc -use-ld=lld -Xlinker -z -Xlinker nostart-stop-gc -Xlinker -z -Xlinker pack-relative-relocs -Xswiftc -Xfrontend -Xswiftc -function-sections); echo "$(date -u +%H:%M:%S) swift $n"
  for v in plain order; do o=(); [ $v = order ] && o=(-Xlinker --symbol-ordering-file=$HOME/v/data/order/LoomDesktop-all.txt -Xlinker --no-warn-symbol-ordering); swift build "${a[@]}" "${o[@]}" > $R/log/cs-$n-$v.log 2>&1 || { echo "$n failed"; grep -m3 error: $R/log/cs-$n-$v.log; exit 1; }
    cp .build/x86_64-unknown-linux-gnu/release/LoomDesktop $R/made/$n/LoomDesktop.$v; done
  until [ -e $R/made/$n/profile/ready ]; do sleep 3; done
  for v in plain best; do p=$R/pkg/$n; [ $v = best ] && p+=-best; rm -rf $p; cp -a $R/pkg/main $p; rm -rf $p/demo $p/fixtures $p/*.resources; cp -R demo fixtures .build/x86_64-unknown-linux-gnu/release/Loom_*.resources $p/; s=order; k=profile; [ $v = plain ] && { s=plain; k=plain; }; cp $R/made/$n/LoomDesktop.$s $p/LoomDesktop; cp $R/made/$n/$k/libloom_gpui.so $p/$L/; cp $R/made/$n/$k/libloom_gpui.so $p/; echo "$n ${c#*:}" > $p/commit; done; rm -rf .build; echo "$(date -u +%H:%M:%S) $n packed"; }
export -f one; export R L; printf '%s\n' $C | xargs -P 2 -I{} bash -c 'one {}'; say done
