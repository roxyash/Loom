. ~/kit/env.sh; for i in $(seq 1200); do grep -qE '^rc' $R/log/plain-w5.log && break; sleep 1; done; grep -q '^rc 0' $R/log/plain-w5.log || { echo rc plain failed; exit 1; }
cd $R/tree-test; git checkout -q --detach 62e6fad5; cp $R/lib-tree-w5/libloom_gpui.so $R/lib-plain/; cd Devkit/desktop; export LOOM_HOST_LIBRARY=$R/lib-plain; touch Package.swift
swift build --build-tests -Xswiftc -gnone; rc=$?; mkdir -p $R/bundle-w5; cp .build/debug/LoomDesktopPackageTests.xctest $R/bundle-w5/; cp -r .build/debug/*.resources $R/bundle-w5/; echo rc $rc $(date +%T)
