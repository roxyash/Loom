#!/bin/bash
# swiftvariants.sh : after swiftprofile.sh all: program with a section per function and the ordering file, -Osize for LoomDesktop alone, for LoomCore alone (in the build folder of the base, so only what hangs on it is compiled again), then the profile of the three other scenes
export R=$HOME/r BASE=main; cd ~/v; say() { echo "$(date -u +%H:%M:%S) $*"; }; while pgrep -f 'swiftprofile.sh all' >/dev/null; do sleep 5; done; T=$R/tree; B=$T/Devkit/desktop/.build
say desktop -Osize; cd $T; cp Devkit/desktop/Package.swift $R/Package.desktop
python3 - <<'P'
import pathlib
p=pathlib.Path("Devkit/desktop/Package.swift"); t=p.read_text(); n=t.count("            swiftSettings: capture + portable,\n"); assert n==1, n
p.write_text(t.replace("            swiftSettings: capture + portable,\n","            swiftSettings: capture + portable + [.unsafeFlags([\"-Osize\"])],\n"))
P
git diff --stat; SCRATCH=$B ~/v/scripts/swift.sh osize-desktop; cp $R/Package.desktop Devkit/desktop/Package.swift
say core -Osize; python3 - <<'P'
import pathlib, re
p = pathlib.Path("Package.swift"); t, n = re.subn(r'(\.target\(name: "LoomCore", dependencies: \[[^]]*\])\)', r'\1, swiftSettings: [.unsafeFlags(["-Osize"])])', p.read_text()); assert n == 1, n; p.write_text(t)
P
git diff | grep '^[+-]'; SCRATCH=$B ~/v/scripts/swift.sh osize-core; git checkout -q Package.swift; git status --short | head -5
say sections; ~/v/scripts/swift.sh sections -Xswiftc -Xfrontend -Xswiftc -function-sections
for s in all other; do SCRATCH=$R/swift-sections ~/v/scripts/swift.sh sections-order-$s -Xswiftc -Xfrontend -Xswiftc -function-sections -Xlinker --symbol-ordering-file=$HOME/v/data/order/LoomDesktop-$s.txt -Xlinker --no-warn-symbol-ordering; done
say profile other; ~/v/scripts/swiftprofile.sh other; say done
