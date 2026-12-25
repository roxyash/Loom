# suite2.sh BUNDLE LIB TAG PARTS : complete test list of the bundle, split over PARTS processes by whole classes, balanced by count, SceneCarryTests left out (run on their own)
. ~/kit/env.sh; cd $R/tree-proof/Devkit/desktop; export LD_LIBRARY_PATH=$2 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
out=$R/suite/$3; mkdir -p $R/suite; [ ! -e $out ] || mv $out $out.$(date +%s); mkdir -p $out; bundle=$1/LoomDesktopPackageTests.xctest
$bundle -l 2>/dev/null | grep '/' | grep -v 'SceneCarryTests' > $out/all; echo "tests $(wc -l < $out/all)"
awk -F'[/]' '{print $1}' $out/all | sort | uniq -c | sort -rn | awk -v n=$4 -v o=$out '{m=0; for(i=1;i<n;i++) if (s[i]<s[m]) m=i; s[m]+=$1; print $2 > (o "/part" m)}'
for ((i=0;i<$4;i++)); do (sed 's/$/\//' $out/part$i | grep -F -f - $out/all | split -l 700 - $out/n$i.
 for f in $out/n$i.??; do $bundle "$(paste -sd, $f)" > $f.log 2>&1; echo "part $(basename $f) rc $? $(grep -E 'Executed' $f.log | tail -1)"; done) & done; wait
echo failing:; grep -hE "error: " $out/*.log | grep -oE "[A-Za-z0-9_]+Tests?\.test[A-Za-z0-9_]+" | sort | uniq -c; echo rc done
