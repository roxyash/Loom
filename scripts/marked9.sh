. ~/kit/env.sh; bash ~/kit/marked.sh app > $R/log/marked-w9.log 2>&1; bash ~/kit/cargotest.sh > $R/log/cargotest9.log 2>&1
until grep -qE '^rc|error:' $R/log/release-w5.log; do sleep 2; done; bash ~/kit/release.sh app w9
