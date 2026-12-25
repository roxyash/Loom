. ~/kit/env.sh; bash ~/kit/plain.sh tree-w5 > $R/log/plain-w8.log 2>&1; mkdir -p $R/lib-w8; cp $R/lib-tree-w5/libloom_gpui.so $R/lib-w8/; cp $R/lib-w8/libloom_gpui.so $R/lib-plain/
cd $R/tree-test; git checkout -q -f --detach 1ad30384; bash ~/kit/dbg.sh w8 > $R/log/dbg-w8.log 2>&1
bash ~/kit/marked.sh app > $R/log/marked-w8.log 2>&1
