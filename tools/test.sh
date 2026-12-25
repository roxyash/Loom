#!/bin/bash
# test.sh FILTER... : debug library and debug tests of the edit tree, one process per filter
export PATH=/opt/swift/usr/bin:$PATH GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json)
cd ~/r/edit/Devkit/gpui && CARGO_TARGET_DIR=~/r/target-test cargo rustc --locked --lib --crate-type cdylib --features capture --message-format=json-render-diagnostics -- -C link-arg=-Wl,-soname,libloom_gpui.so 2> ~/r/log/test-lib.log | python3 ../desktop/package-library.py libloom_gpui.so > ~/r/log/test-lib.path || { tail -20 ~/r/log/test-lib.log; exit 1; }
export LOOM_HOST_LIBRARY=$(cat ~/r/log/test-lib.path) LD_LIBRARY_PATH=$(cat ~/r/log/test-lib.path); echo "$LOOM_HOST_LIBRARY"
cd ~/r/edit/Devkit/desktop && swift build --build-tests -j 3 > ~/r/log/tests-build.log 2>&1 || { grep "error:" -A6 ~/r/log/tests-build.log | head -40; exit 1; }
rm -f ~/r/log/test-run-*.log; for f in "$@"; do swift test --skip-build --filter "$f" > ~/r/log/test-run-$(echo $f | tr -c 'A-Za-z0-9\n' _).log 2>&1 & done; wait
ls ~/r/log/test-run-*.log 2>/dev/null | grep -q . && grep -E "error:|Executed|Fatal|crash" ~/r/log/test-run-*.log | sed "s/.*test-run-//" | cut -c1-300 | sort | uniq -c | sort -rn | head -40; true
