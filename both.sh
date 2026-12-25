# both.sh NAME [COMMIT] : tree (if COMMIT is given), library and Swift part side by side, linked once more when the library is there, packed
[ -n "$2" ] && (cd /home/user/Loom && R=$HOME/r ONLY_TREE=1 ~/kit/tools/prepare.sh $2 $1)
bash ~/kit/lib.sh $1 & bash ~/kit/app.sh $1; wait; bash ~/kit/app.sh $1 && bash ~/kit/pack.sh $1 $1 $1
