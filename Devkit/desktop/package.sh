#!/usr/bin/env bash
cd "$(dirname "$0")/../.."
root=$PWD
out=$root/Devkit/desktop/dist/LoomDesktop
mkdir -p "$out" Tests/MutationTests
cat mutations/manifest.swift >> Package.swift
cp Tests/LoomTests/{CompilerScope,Interpolation,LexerSource,SourceIdentity,FileModuleCache}Tests.swift Tests/LoomToolsPortableTests/PortableCheckTests.swift Tests/MutationTests/
try() {
  if ! swift build --build-tests > "$out/$1.build" 2>&1; then echo "$1: BUILD FAILED: $(grep -m 2 error: "$out/$1.build")"; return; fi
  timeout 600 swift test --skip-build > "$out/$1.log" 2>&1
  echo "$1: $(grep -a Executed "$out/$1.log" | tail -1 | xargs) :: $(grep -aoE "error: [A-Za-z]+\.test[A-Za-z]+" "$out/$1.log" | sort | uniq -c | awk '{print $3" x"$1}' | xargs)"
}
{
  try plain
  for change in $(python3 mutations/mutate.py); do
    python3 mutations/mutate.py "$change" || { echo "$change: NOT APPLIED"; continue; }
    try "$change"
    git checkout -q HEAD -- Sources
  done
  echo ALL DONE
} | tee "$out/result.txt"
tar -czf "$out.tar.gz" -C Devkit/desktop/dist LoomDesktop
