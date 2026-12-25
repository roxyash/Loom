# both.sh NAME : library and Swift part side by side, linked once more when the library is there, then packed
bash ~/kit/lib.sh $1 & bash ~/kit/app.sh $1; wait; bash ~/kit/app.sh $1 && bash ~/kit/pack.sh $1 $1 $1
