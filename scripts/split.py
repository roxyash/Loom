#!/usr/bin/env python3
"""split.py FOLDER SCENE SIDE... : samples of perf.sh, main thread, only between the first and the last mark, as ms per step.
Every sample has one place (the nearest frame of the call chain that is in a rule, from the leaf outwards, the rules in LATE only if no other one is in the chain) and one matter (kernel, malloc, copy, driver, own).
--top N lists the N largest leaf functions of each side, --chain REGEX the callers of a leaf, --kernel what the kernel was asked for, --steps EXPR only the steps i for which EXPR is true, as i%45>10 and i%6"""
import bisect, collections, glob, json, os, re, subprocess, sys, pickle
args = sys.argv[1:]
def option(name, default=None):
    if name in args:
        i = args.index(name); v = args[i + 1]; del args[i:i + 2]; return v
    return default
top = int(option("--top", 0)); chain = option("--chain"); only = option("--place"); depth = int(option("--depth", 6)); chosen = option("--steps"); wanted = {i for i in range(240) if eval(chosen, {"i": i})} if chosen else set(range(240))
folder, scene, *sides = args
PERF = os.environ.get("PERF") or sorted(glob.glob("/usr/lib/linux-tools*/perf"))[0]
DRIVER = re.compile(r"libvulkan_lvp|libgallium|libLLVM|libvulkan\.so|libxcb|libX11|frame_meter")
PLACES = {
 "loom": [
  ("frame meter", r"frame_meter|namespace\)::mark\(\)"),
  ("bench: pictures", r"BenchPictures|BenchC_6frames"),
  ("present", r"Queue>::present|::queue_present|surface_present|vk_queue_present"),
  ("acquire", r"::get_current_texture"),
  ("submit", r"Queue>::submit"),
  ("photos and glyphs into the atlas", r"wgpu_atlas|cosmic_text_system|zeno\[|swash\["),
  ("write instances", r"::write_instance|::write_path_tiles|::prepare_instance_data"),
  ("wgpu encoding", r"encode_render_pass|::encode_scene|CommandEncoder>::finish|::begin_render_pass"),
  ("wgpu poll", r"Device>::poll|::maintain"),
  ("renderer, rest", r"gpui_renderer_wgpu"),
  ("stage: Rust calls of the painter", r"desktop::stage::Stage>|\bloom_(?!host|gpui)\w+$|desktop::media::"),
  ("damage", r"scene::damage::"),
  ("Loom scene into GPUI", r"desktop::stage::Scene>::paint"),
  ("GPUI Window::draw", r"gpui\[\w+\]::window::Window>::(draw|present|paint_view|prepaint)"),
  ("tick", r"5BenchC4tick|6ScreenC6scroll"),
  ("layout", r"13LayoutSessionC"),
  ("Swift paint", r"11LoomDesktop7Painter|11LoomDesktop9Typesetter|11LoomDesktop10Typesetter"),
  ("Swift, rest", r"\$s11LoomDesktop(?!0a|0B0O)|\$s8LoomCore"),
  ("Loom host in Rust", r"loom_gpui\[\w+\]|loom_host_(?!run)"),
  ("event loop and X11", r"calloop|polling\[|x11|gpui\[|_start"),
 ],
 "gtk": [
  ("frame meter", r"frame_meter|\bmark\(\)"),
  ("present", r"end_frame|queue_present|QueuePresent"),
  ("acquire", r"begin_frame|acquire_next|AcquireNext"),
  ("submit", r"gsk_gpu_frame_submit|gsk_vulkan_frame_submit|QueueSubmit"),
  ("photo into texture", r"upload|cached_texture|gsk_gpu_cache_|gsk_gpu_atlas"),
  ("wait and clean", r"gsk_gpu_frame_wait|gsk_gpu_frame_cleanup|vulkan_frame_cleanup|gsk_gpu_device_gc|gsk_gpu_cache_gc"),
  ("GSK nodes to ops", r"node_processor|gsk_gpu_|gsk_vulkan_|gsk_renderer"),
  ("scene of the program", r"Player|Stage|stage|MediaGrid|ZoomGrid|SearchList|Drawing|Pictures|Script|native-baseline"),
  ("GTK widgets and clock", r"gtk_|gdk_|gsk_|_gdk|_gtk"),
 ],
}
LATE = {"Swift, rest", "Loom host in Rust", "event loop and X11", "GTK widgets and clock"}
RULES = {k: [(n, re.compile(r)) for n, r in v] for k, v in PLACES.items()}
MALLOC = re.compile(r"^(_int_|__libc_)?(malloc|free|calloc|realloc|memalign|posix_memalign|aligned_alloc|cfree)|^(_int_|unlink_chunk|malloc_consolidate|systrim|sysmalloc|tcache_|__libc_(malloc|free|calloc|realloc))|swift_(slow|)?(alloc|dealloc)|swift_(slowAlloc|slowDealloc|allocObject|deallocClassInstance)|g_malloc|g_free|g_slice")
COPY = re.compile(r"memcpy|memmove|memset|bzero|memcmp")
def is_kernel(dso): return "kernel" in dso or dso.startswith("[") and dso != "[vdso]"
memo = {}
def place_of(symbol, dso, rules):
    k = (symbol, dso)
    if k not in memo:
        text = symbol + " " + os.path.basename(dso); memo[k] = next((n for n, r in rules if r.search(text)), None)
    return memo[k]
def load(path):
    store = path + ".pickle"
    if os.path.exists(store) and (not os.path.exists(path + ".data") or os.path.getmtime(store) > os.path.getmtime(path + ".data")): return pickle.load(open(store, "rb"))
    d = json.load(open(path + ".meter")); marks = [m[0] for m in d["marks"]]; pid = d["pid"]; found = []
    p = subprocess.Popen([PERF, "script", "-i", path + ".data", "--tid", str(pid), "--no-inline", "-F", "tid,time,period,ip,sym,dso", "--ns"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, errors="replace")
    step = None; frames = []; weight = 0
    def close():
        if step is not None and frames: found.append((step, weight, tuple(frames)))
    line_of = re.compile(r"^\s+[0-9a-f]+ (.*) \(([^()]*(?:\([^()]*\))?)\)$")
    for line in p.stdout:
        line = line.rstrip("\n")
        if not line: close(); step = None; frames = []; continue
        if line[0] in " \t" and frames is not None and (m := line_of.match(line)): frames.append((m[1], m[2])); continue
        m = re.match(r"\s*(\d+)\s+(\d+)\.(\d+):\s+(\d+)", line)
        if m:
            t = int(m[2]) * 10**9 + int(m[3]); at = bisect.bisect_right(marks, t) - 1; frames = []
            step = at if 0 <= at < len(marks) - 1 else None; weight = int(m[4])
    close(); names = sorted({x for _, _, f in found for x, _ in f if x.startswith(("_R", "_ZN"))})
    if names:
        table = dict(zip(names, subprocess.run(["c++filt"], input="\n".join(names), capture_output=True, text=True).stdout.split("\n"))); found = [(a, b, tuple((table.get(x, x), l) for x, l in f)) for a, b, f in found]
    own = sum(b[1] - a[1] for a, b in zip(d["marks"], d["marks"][1:])) / 1e6
    r = {"samples": found, "steps": len(marks) - 1, "clock": own}; pickle.dump(r, open(store, "wb")); return r
def strip(s): return re.sub(r"\+0x[0-9a-f]+$", "", s)
tables = {}
for side in sides:
    memo.clear(); kind = "gtk" if side.startswith("gtk") else "loom"; rules = RULES[kind]
    runs = [load(p) for p in sorted({q.rsplit(".", 1)[0] for q in glob.glob(f"{folder}/{scene}-{side}-[0-9]*") if q.endswith((".data", ".pickle"))})]
    steps = len(runs) * len(wanted); cell = collections.Counter(); leaf = collections.Counter(); asked = collections.Counter(); callers = collections.Counter()
    for r in runs:
        for step, weight, frames in r["samples"]:
            if step not in wanted: continue
            ms = weight / 1e6 / steps; user = 0
            while user < len(frames) and is_kernel(frames[user][1]): user += 1
            rest = frames[user:]; name = strip(rest[0][0]) if rest else "?"
            if user: matter = "kernel"
            elif MALLOC.search(name): matter = "malloc"
            elif COPY.search(name): matter = "copy"
            elif DRIVER.search(rest[0][1]): matter = "driver"
            else: matter = "own"
            found = [q for s, l in rest if (q := place_of(strip(s), l, rules))]
            place = next((q for q in found if q not in LATE), found[0] if found else "other")
            cell[place, matter] += ms
            if only and not re.search(only, place): continue
            leaf[matter, strip(frames[0][0])[:110], os.path.basename(frames[0][1])] += ms
            if user:
                entry = strip(frames[user - 1][0]); inner = next((strip(s) for s, _ in reversed(frames[:user]) if re.search(r"__x64_sys|exc_page_fault|asm_sysvec|sysvec|schedule|do_user_addr|irq|handle_mm", s)), strip(frames[user - 1][0]))
                asked[inner, name[:80]] += ms
            if chain and re.search(chain, strip(frames[0][0])): callers[" < ".join(strip(s)[:90] for s, _ in frames[1:1 + depth])] += ms
    tables[side] = cell; whole = sum(cell.values()); matters = ["own", "driver", "malloc", "copy", "kernel"]
    print(f"\n### {scene}, {side}: {len(runs)} runs, {whole:.3f} ms per step from samples, {sum(r['clock'] for r in runs) / sum(r['steps'] for r in runs):.3f} ms from the thread clock over all steps\n\n| part | all | " + " | ".join(matters) + " |\n|---|---|" + "---|" * len(matters))
    for name in sorted({p for p, _ in cell}, key=lambda p: -sum(cell[p, m] for m in matters)): print(f"| {name} | {sum(cell[name, m] for m in matters):.3f} | " + " | ".join(f"{cell[name, m]:.3f}" for m in matters) + " |")
    print(f"| sum | {whole:.3f} | " + " | ".join(f"{sum(v for (p, x), v in cell.items() if x == m):.3f}" for m in matters) + " |")
    if top:
        print("\nleaf functions, ms per step"); [print(f"{v:.4f} {k[0]:7s} {k[1]} [{k[2]}]") for k, v in leaf.most_common(top)]
        print("\nkernel, by entry and the user function that asked"); [print(f"{v:.4f} {k[0]} < {k[1]}") for k, v in asked.most_common(top)]
    if chain: print("\ncallers of " + chain); [print(f"{v:.4f} {k}") for k, v in callers.most_common(top or 25)]
