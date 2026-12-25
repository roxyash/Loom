# sync.sh TREE [COMMIT FILE...] : sources of tree-six into $R/alt/TREE, build folders stay, FILEs as of COMMIT
t=~/r/alt/$1; rsync -rlc --delete --exclude .build --exclude target --exclude .git --exclude dist ~/r/tree-six/ $t/; c=$2; shift; [ $# -gt 0 ] && shift; for f in "$@"; do git -C ~/r/tree-six show $c:$f > $t/$f; done
