# ns.sh TREE COMMAND... : runs COMMAND with $R/alt/TREE at the path of tree-six and its own /tmp, seen only by this process
t=$1; shift; mkdir -p ~/r/alt/tmp/$t; exec unshare -m bash -c 'mount --bind "$1" "$2" && mount --bind "$3" /tmp && shift 3 && exec "$@"' _ ~/r/alt/$t ~/r/tree-six ~/r/alt/tmp/$t "$@"
