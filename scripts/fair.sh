#!/bin/bash
# fair.sh : throwaway, the Swift program of mix with the proposal for the photo worker (worker/bench.patch), $R/pkg/mixfair and $R/pkg/c3fair
. ~/kit/env.sh; until grep -q "^exporter" ~/r/log/gtk-setup.out; do sleep 3; done
cd ~/r/tree-mix/Devkit/desktop; s=$(date +%s); LOOM_HOST_LIBRARY=$R/tree-mix/Devkit/gpui/target/release nice swift build -c release --product LoomDesktop --static-swift-stdlib -Xlinker --no-export-dynamic > $R/log/fair.log 2>&1; echo "fair rc $? $(( $(date +%s)-s )) s"
cp -a $R/pkg/mix $R/pkg/mixfair; cp .build/release/LoomDesktop $R/pkg/mixfair/
