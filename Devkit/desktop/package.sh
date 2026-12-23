#!/usr/bin/env bash
cd "$(dirname "$0")/../.."
root=$PWD
out=$root/Devkit/desktop/dist/LoomDesktop
mkdir -p "$out"
(cd Devkit/gpui && cargo rustc --release --locked --lib --crate-type cdylib --features capture -- -C link-arg=-Wl,-soname,libloom_gpui.so) || exit 1
export LOOM_HOST_LIBRARY=$root/Devkit/gpui/target/release LD_LIBRARY_PATH=$root/Devkit/gpui/target/release
try() {
  if ! (cd Devkit/desktop && swift build --build-tests) > "$out/$1.build" 2>&1; then echo "$1: BUILD FAILED: $(grep -m 2 error: "$out/$1.build")"; return; fi
  (cd Devkit/desktop && timeout 600 swift test --skip-build --filter "PreludeTests|ModuleFolderTests") > "$out/$1.log" 2>&1
  echo "$1: $(grep -a Executed "$out/$1.log" | tail -1 | xargs) :: $(grep -aoE "error: [A-Za-z]+\.test[A-Za-z]+" "$out/$1.log" | sort | uniq -c | awk '{print $3" x"$1}' | xargs)"
}
{
  try plain
  for change in $(python3 mutations/mutate.py); do
    python3 mutations/mutate.py "$change" || { echo "$change: NOT APPLIED"; continue; }
    try "$change"
    git checkout -q HEAD -- Devkit/desktop/Sources
  done
  echo ALL DONE
} | tee "$out/result.txt"
tar -czf "$out.tar.gz" -C Devkit/desktop/dist LoomDesktop
