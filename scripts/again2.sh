# again2.sh : the first scene again under load, raw pictures of the steps that varied
. ~/kit/env.sh; cd ~/kit/tools; cp -a $R/shots/media-grid-zoom $R/shots/third-media-grid-zoom
bash pair.sh media-grid-zoom 2,26,74,98 main main+ fixed fixed+ boxes > $R/log/pair-again2-zoom.log 2>&1; echo AGAIN2
