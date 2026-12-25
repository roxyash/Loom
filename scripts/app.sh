# app.sh NAME : Swift part of tree-NAME, release
. ~/kit/env.sh; cd $R/tree-$1/Devkit/desktop; s=$SECONDS; export LOOM_HOST_LIBRARY=$R/tree-$1/Devkit/gpui/target/release; mkdir -p $LOOM_HOST_LIBRARY
swift build -c release --static-swift-stdlib -Xlinker --no-export-dynamic -Xswiftc -use-ld=lld -Xlinker -z -Xlinker nostart-stop-gc -Xlinker -z -Xlinker pack-relative-relocs > $R/log/app-${TAG:-$1}.log 2>&1
echo "app $1 rc $? $((SECONDS-s)) s"
