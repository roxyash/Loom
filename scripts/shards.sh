# shards.sh TESTBINARY TAG N [FILTER] : every listed test, spread over N processes
b=$(ls -t $1 | head -1); o=~/r/rs/$2; n=$3; rm -rf $o; mkdir -p $o; cd ${DIR:-~/r/tree-test/Devkit/gpui}
$b --list 2>/dev/null | sed -n 's/: test$//p' | grep -E "${4:-.}" > $o/all
awk -v n=$n -v o=$o '{print > (o "/n" NR%n)}' $o/all; s=$(date +%s)
for ((i=0;i<n;i++)); do (mapfile -t t < $o/n$i; $b --exact --test-threads=2 "${t[@]}" > $o/log$i 2>&1; echo "rc $?" >> $o/log$i) & done; wait
echo "$2: listed $(wc -l < $o/all), ok $(cat $o/log? | grep -cE '^test .* ok$|^ok$'), $(grep -h '^test result' $o/log? | awk '{p+=$4;f+=$6;g+=$8} END{print p" passed "f" failed "g" ignored"}'), $(( $(date +%s)-s )) s"; grep -h "FAILED$" $o/log?
