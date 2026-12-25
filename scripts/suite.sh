# suite.sh PACKAGEDIR TAG PARTS [REGEX] : lists the test classes, splits them over PARTS processes of the built bundle
. ~/kit/env.sh; cd $1; export LOOM_HOST_LIBRARY=${LIB:-$R/lib-plain} LD_LIBRARY_PATH=${LIB:-$R/lib-plain}
out=$R/suite/$2; rm -rf $out; mkdir -p $out
swift test list --skip-build 2>/dev/null | grep '/' | grep -E "${4:-.}" > $out/all
bundle=$(ls -d .build/debug/*PackageTests.xctest); echo "tests $(wc -l < $out/all) bundle $bundle"
awk -F'[/]' '{print $1}' $out/all | sort | uniq -c | sort -rn | awk -v n=$3 '{print $2 > "'$out'/part" (NR-1)%n}'
for ((i=0;i<$3;i++)); do (grep -E "^($(paste -sd'|' $out/part$i))/" $out/all | tr '\n' ',' | sed 's/,$//' > $out/names$i
 xargs -a $out/names$i -d ',' printf '%s\n' | split -l 700 - $out/n$i.
 for f in $out/n$i.*; do $bundle "$(paste -sd, $f)" > $f.log 2>&1; echo "part $f rc $? $(grep -E 'Executed' $f.log | tail -1)"; done) & done; wait
grep -hE "error: " $out/*.log | grep -oE "[A-Za-z0-9_]+Tests?\.test[A-Za-z0-9_]+" | sort | uniq -c
