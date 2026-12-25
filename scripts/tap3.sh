# tap3.sh : packages of check-wheel-21 and check-tap-1 (trees of their own, check-tap-1 has the host library of 30), then 29 and 28 in the tree of 30
. ~/kit/env.sh
(bash ~/kit/release.sh w21 w21 > $R/log/release-w21.log 2>&1) & (bash ~/kit/release.sh tap1 t1 > $R/log/release-t1.log 2>&1) & wait; echo first two done
bash ~/kit/switch.sh app e952b2bc w29 && bash ~/kit/switch.sh app 1d37845e w28; echo rc done
