# fix.sh : programs and debug bundles of search and all with the shorter question in isAway
bash ~/kit/swiftpkg.sh search2=check-ready-search=maincheck all2=check-ready-all=boxes
sed -i 's/for n in search again all/for n in search all/' ~/kit/bundles.sh; bash ~/kit/bundles.sh
