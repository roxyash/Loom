#!/bin/bash
# total.sh PKG:SCENE[:NAME=VALUE...] ... : callgrind over the whole run, all threads, the software driver draws. One file per thread at the end, no parts.
# Numbers: $R/total/TAG/threads.json (thread, M instructions). JOBS programs at a time (default 2).
: "${R:=$HOME/r}"; export R T=$(cd "$(dirname "$0")" && pwd); export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY LP_NO_RAST
one() {
  IFS=: read -r pkg scene sets <<< "$1"; IFS=: read -ra pairs <<< "$sets"; out=$R/total/$(echo "$1" | tr ":=,+" "-___"); rm -rf $out; mkdir -p $out
  Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out/display > /dev/null 2>&1 & x=$!
  for i in $(seq 100); do [ -s $out/display ] && break; sleep 0.1; done
  export DISPLAY=:$(tr -d '[:space:]' < $out/display); began=$(date +%s)
  $R/tool/hold $scene 7200 > $out/focus 2>&1 & h=$!
  (cd $R/pkg/$pkg && exec env LD_PRELOAD=$R/tool/start.so "${pairs[@]}" valgrind --tool=callgrind --instr-atstart=no --fair-sched=yes --separate-threads=yes --dump-line=no --callgrind-out-file=$out/cg ./LoomDesktop --bench $scene --frames 240 --json $out/report.json) > $out/log 2>&1; rc=$?
  kill $h $x 2>/dev/null
  python3 -I - $out <<'P'
import sys, glob, json, re
rows = []
for path in glob.glob(sys.argv[1] + "/cg-*"):
    text = open(path, errors="replace").read(); total = re.search(r"^(?:totals|summary): (\d+)", text, re.M)
    rows.append((int(path.rsplit("-", 1)[1]), int(total.group(1)) / 1e6 if total else 0, len(re.findall(r"llvmpipe|swrast|lvp_", text))))
json.dump(sorted(rows), open(sys.argv[1] + "/threads.json", "w")); s = sum(r[1] for r in rows); m = sum(r[1] for r in rows if r[0] == 1)
print(f"threads {len(rows)}, all {s:.1f}, main thread {m:.1f}, others {s - m:.1f} M")
P
  echo "$1 rc $rc $(( $(date +%s) - began )) s"
}
export -f one; printf '%s\n' "$@" | xargs -P ${JOBS:-2} -I{} bash -c 'one "{}" 2>&1 | paste -sd" "'
