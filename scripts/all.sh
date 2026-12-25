# all.sh : the order: counts of main and 30, then their pictures beside the other packages, then the other counts and pictures
. ~/kit/env.sh; cd ~/kit/tools; S=media-grid-zoom
until grep -q "^rc done" $R/log/tap1.log; do sleep 3; done
JOBS=4 ./count.sh main:$S:LOOM_APP=1 main:$S:LOOM_APP=2 w30:$S:LOOM_APP=1 w30:$S:LOOM_APP=2 > $R/log/count-1.log 2>&1; echo first counts done
bash ~/kit/tap3.sh > $R/log/tap3.log 2>&1 &
for v in 1 2; do ./pair.sh $S - main:LOOM_APP=$v main+:LOOM_APP=$v w30:LOOM_APP=$v; done > $R/log/pair-1.log 2>&1; echo first pictures done
until grep -q "first two done" $R/log/tap3.log; do sleep 3; done
JOBS=2 ./count.sh w21:$S:LOOM_APP=1 w21:$S:LOOM_APP=2 t1:$S:LOOM_APP=1 t1:$S:LOOM_APP=2 > $R/log/count-2.log 2>&1; echo second counts done
wait; JOBS=4 ./count.sh w29:$S:LOOM_APP=1 w29:$S:LOOM_APP=2 w28:$S:LOOM_APP=1 w28:$S:LOOM_APP=2 > $R/log/count-3.log 2>&1; echo third counts done
for v in 1 2; do ./pair.sh $S - w29:LOOM_APP=$v w28:LOOM_APP=$v t1:LOOM_APP=$v; for p in w29 w28 t1; do python3 -I clean-pair.py $R/shots/$S - main-LOOM_APP_$v $p-LOOM_APP_$v; done; done > $R/log/pair-2.log 2>&1; echo rc done
