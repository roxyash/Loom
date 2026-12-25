# classes.sh DIR OUT PROCESSES CLASS... : every test of the classes in its own process, prints the failures
. ~/kit/env.sh; cd $R/tree-six/$1; o=$R/suite/$2; n=$3; shift 3; rm -rf $o; mkdir -p $o; export LD_LIBRARY_PATH=$R/tree-six/Devkit/gpui/target/release LOOM_HOST_LIBRARY=$R/tree-six/Devkit/gpui/target/release
b=$(ls -d .build/debug/*PackageTests.xctest | head -1)
for c in "$@"; do grep -rl "class $c\b" Tests | xargs grep -ho "func test[A-Za-z0-9_]*" | cut -c6- | sort -u | sed "s|^|$(basename $(dirname $(grep -rl "class $c\b" Tests | head -1))).$c/|"; done > $o/all
xargs -a $o/all -P $n -I{} bash -c 'f='$o'/$(echo {} | tr / _).log; '$b' {} > $f 2>&1; echo $? > $f.rc'
echo "tests $(wc -l < $o/all) failed $(grep -Lx 0 $o/*.rc | wc -l)"; grep -Lx 0 $o/*.rc | xargs -n1 basename 2>/dev/null; grep -L "Executed 1 test" $o/*.log | head
