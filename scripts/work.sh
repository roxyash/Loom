# work.sh NAME COMMIT : a second tree for NAME, shown at the path of tree-six to its own processes only, so that the build of tree-six stays incremental
. ~/kit/env.sh; n=$1; mkdir -p $R/alt/$n; [ -d $R/alt/$n/Devkit ] || cp -a --reflink=auto $R/tree-six/. $R/alt/$n/
