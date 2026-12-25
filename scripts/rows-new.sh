# rows-new.sh : library and tests of the commit on the newest main, side by side, then the classes and the complete suite
. ~/kit/env.sh; mkdir -p $R/lib-new
(bash ~/kit/rust.sh fix > $R/log/rust-new.out 2>&1; cp $R/lib-fix/libloom_gpui.so $R/lib-new/) & sed -i 's#lib-main#lib-fix#' ~/kit/rows-build.sh ~/kit/rows-test.sh
mkdir -p $R/lib-fix; bash ~/kit/debug.sh fix $R/lib-fix > /dev/null; wait; bash ~/kit/rows-build.sh new || { echo build failed; tail -5 $R/log/build.out; exit 1; }
echo "built $(date +%T)"; bash ~/kit/rows-suite.sh $R/bundle-new $R/lib-fix new 4
