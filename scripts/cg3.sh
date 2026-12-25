. ~/kit/env.sh; cd ~/kit/tools; until grep -qE '^rc|error:' $R/log/release-w14.log; do sleep 2; done
./pair.sh media-grid-zoom - w14:LOOM_APP=1 w14:LOOM_APP=2; python3 -I clean-pair.py $R/shots/media-grid-zoom - main-LOOM_APP_1 w14-LOOM_APP_1; python3 -I clean-pair.py $R/shots/media-grid-zoom - main-LOOM_APP_2 w14-LOOM_APP_2; echo pictures done
JOBS=2 ./count.sh w14:media-grid-zoom:LOOM_APP=1 w14:media-grid-zoom:LOOM_APP=2 main:chat-fling-live mainb:chat-fling-live w14:chat-fling-live main:search-typing mainb:search-typing w14:search-typing; echo rc done
