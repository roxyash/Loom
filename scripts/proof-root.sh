# proof-root.sh TREE : root target LoomTests, debug, split by classes over 3 processes
. ~/kit/env.sh; cd $R/$1; swift build --build-tests -Xswiftc -gnone > $R/log/root-$1.log 2>&1; echo "build rc $? $(date +%T)"; grep -E ' error:' $R/log/root-$1.log | sort -u | head -5
b=$(ls -d $PWD/.build/debug/*PackageTests.xctest | head -1); o=$R/suite/root-$1; rm -rf $o; mkdir -p $o; $b -l 2>/dev/null | grep '^LoomTests\.' > $o/all; [ -s $o/all ] || { $b -l | sed 's/\..*//' | sort | uniq -c | head -40; }
echo "tests $(wc -l < $o/all)"; sed 's/\/.*//' $o/all | sort | uniq -c | sort -rn | awk -v o=$o '{m=0; for(i=1;i<3;i++) if (s[i]<s[m]) m=i; s[m]+=$1; print $2 "/" > (o "/part" m)}'
for i in 0 1 2; do (grep -F -f $o/part$i $o/all | split -l 700 - $o/n$i.; for f in $o/n$i.??; do $b "$(paste -sd, $f)" > $f.log 2>&1; echo "$(basename $f) rc $? $(grep Executed $f.log | tail -1)"; done) & done; wait
echo failing:; grep -hE "error: " $o/*.log | grep -oE "[A-Za-z0-9_]+\.test[A-Za-z0-9_]+" | sort | uniq -c; echo rc done
