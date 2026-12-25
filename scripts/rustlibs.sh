# rustlibs.sh : takes the finished dependencies of tree-main, then the other libraries
until grep -qE "Finished .release" ~/r/log/package-main.log; do sleep 2; done
echo "main library $(date +%T)"; mkdir -p ~/r/tree-b/Devkit/gpui; cp -a ~/r/tree-main/Devkit/gpui/target ~/r/tree-b/Devkit/gpui/
bash ~/kit/so.sh mainplain=b692297d+plain boxes=check-ready-boxes boxesplain=check-ready-boxes+plain
