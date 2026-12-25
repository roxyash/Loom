# spell2.sh SECONDS : the failing test against both libraries at the same time, three processes each
. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; end=$(( $(date +%s) + $1 )); o=$R/spell; mkdir -p $o
for l in mainplain finalplain; do for j in 1 2 3; do (while [ $(date +%s) -lt $end ]; do f=$o/$l.$j.$RANDOM; LD_LIBRARY_PATH=$R/so/$l .build/debug/LoomDesktopPackageTests.xctest LoomDesktopTests.FieldSpellingTests/testMarksAreThoseOfTheWholeTextAfterAnyEdits > $f.log 2>&1; done) & done; done; wait
for l in mainplain finalplain; do echo "$l runs $(grep -l Executed $o/$l.*.log | wc -l) failed $(grep -lE 'error:' $o/$l.*.log | wc -l)"; done
