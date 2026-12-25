# lib.sh NAME=... : package of main with the library $R/so/NAME
. ~/kit/env.sh; n=${1%%=*}; until [ -e $R/so/$n/commit ]; do sleep 1; done; rm -rf $R/pkg/$n; cp -a $R/pkg/main $R/pkg/$n; cp $R/so/$n/* $R/pkg/$n/
echo "$(cat $R/pkg/$n/commit) mark $(nm $R/pkg/$n/libloom_gpui.so | grep -c loom_flight_mark) $(sha256sum $R/pkg/$n/libloom_gpui.so | cut -c1-12) $(date +%T)"
