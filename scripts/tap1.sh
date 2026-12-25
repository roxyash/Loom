# tap1.sh : Release packages of main (bed25979) and check-wheel-30 with the bench window, side by side
. ~/kit/env.sh
bash ~/kit/marked.sh main app > $R/log/marked-1.log 2>&1 & a=$!
bash ~/kit/objects.sh main > $R/log/objects-main.log 2>&1 & b=$!
bash ~/kit/objects.sh app > $R/log/objects-w30.log 2>&1 & c=$!
wait $a $b $c
bash ~/kit/release.sh main main > $R/log/release-main.log 2>&1 & bash ~/kit/release.sh app w30 > $R/log/release-w30.log 2>&1 & wait
tail -qn 2 $R/log/{marked-1,release-main,release-w30}.log; echo rc done
