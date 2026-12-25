. ~/kit/env.sh; bash ~/kit/carrytests.sh w20 $R/bundle-w20 $R/lib-w20 SceneCarryTests 2 > $R/log/ct-w20.log 2>&1 & 
. ~/kit/env.sh; bash ~/kit/carrytests.sh w20quiet $R/bundle-w20 $R/lib-w20 QuietPointerTests 1 > $R/log/ct-w20quiet.log 2>&1
until grep -q '^all done' $R/log/mutrun18.log; do sleep 2; done; git -C $R/tree-w5 checkout -q -f --detach dc387e29; bash ~/kit/cargotest.sh > $R/log/cargotest20.log 2>&1; wait; echo rc done
