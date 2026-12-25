# proof-tests.sh TAG BUNDLE LIB JOBS MUT TEST... : each SceneCarry test in a process of its own, with CARRY_MUT=MUT, one line per test and its moved steps
. ~/kit/env.sh; tag=$1; b=$R/bundle-$2/LoomDesktopPackageTests.xctest; export LD_LIBRARY_PATH=$R/lib-$3 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1) CARRY_MUT=$5; j=$4; shift 5
o=$R/runs/$tag; rm -rf $o; mkdir -p $o; export b o; cd $R/tree-proof/Devkit/desktop
[ "$1" = all ] && set -- $($b -l 2>/dev/null | grep 'SceneCarryTests/' | sed 's/.*\///')
one() { l=$o/$1.log; $b LoomDesktopTests.SceneCarryTests/$1 > $l 2>&1; rc=$?; echo "$rc $1 | differs $(grep -c 'differs after step' $l) errors $(grep -c 'error:' $l) | $(grep Executed $l | tail -1 | grep -oE 'in [0-9.]+ ')"; grep -E '^C moved' $l | sed 's/^/      /'; grep 'error:' $l | sed -E 's/.*error: [^:]* : /      E /' | cut -c1-200 | head -6; }
export -f one; printf '%s\n' "$@" | xargs -P $j -I{} bash -c 'x=$(one {}); echo "$x"' | tee $o/summary
