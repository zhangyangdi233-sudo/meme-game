"""used.py ROOT DEPS PACKLIST   which packed files the game's own text can name or needs through something it names; the rest is printed, largest first"""
import os, re, sys, collections
root, deps, packlist = sys.argv[1:4]
need = {}
for line in open(deps, encoding="utf-8"):
    p = line.rstrip("\n").split("\t"); need[p[0][6:]] = [q[6:] for q in p[1:] if q.startswith("res://")]
texts = {}
for d, ds, fs in os.walk(root):
    rel = os.path.relpath(d, root)
    if rel == ".": ds[:] = [x for x in ds if x in ("scripts", "framework", "addons", "content", "scenes", "assets", "shaders")]
    for f in fs:
        if f.endswith((".gd", ".json", ".cfg", ".gdshader", ".gdshaderinc")) or rel == "." and f in ("project.godot",):
            texts[os.path.normpath(os.path.join(rel, f))] = open(os.path.join(d, f), encoding="utf-8", errors="ignore").read()
for p in ("override.cfg", "default_bus_layout.tres"):
    if p in need: texts.setdefault(p, "")
# every piece of text in quotation marks; what is filled in later may be anything
pieces = set()
for p, t in texts.items():
    if p.endswith(".gd"): t = "\n".join(l for l in t.split("\n") if not l.lstrip().startswith("#"))
    pieces |= set(re.findall(r'"([^"\n]{2,200})"', t)) | set(re.findall(r"'([^'\n]{2,200})'", t))
whole = {x for x in pieces if "%" not in x and "{" not in x}
ends = {os.path.basename(x) for x in whole if x}
stems = {os.path.splitext(x)[0] for x in ends} | {x for x in whole if re.fullmatch(r"[\w\-]+", x)}
rx = []
for x in pieces - whole:
    b = x.rsplit("/", 1)[-1]
    parts = re.split(r"%[-0-9.]*[sdf]|\{\w*\}", b)
    if sum(len(q) for q in parts) < 4: continue
    rx.append((re.compile(".*".join(re.escape(q) for q in parts) + "$"), x))
def named(path):
    b = os.path.basename(path); s = os.path.splitext(b)[0]
    if "res://" + path in whole or b in ends: return "its name"
    for r, x in rx:
        if r.match(b): return "pattern " + x
    if s in stems: return "its name without the ending"
    return ""
roots = {}
for p in need:
    n = named(p)
    if n: roots[p] = n
seen = dict(roots); todo = list(roots)
while todo:
    p = todo.pop()
    for q in need.get(p, []):
        if q not in seen: seen[q] = "needed by " + p; todo.append(q)
if __name__ == "__main__":
    imported = {}
    for d, ds, fs in os.walk(os.path.join(root, "assets")):
        for f in fs:
            if f.endswith(".import"):
                src = os.path.relpath(os.path.join(d, f[:-7]), root)
                for x in re.findall(r'"res://(\.godot/imported/[^"]+)"', open(os.path.join(d, f), encoding="utf-8").read()): imported[x] = src
    size = {}
    for line in open(packlist, encoding="utf-8"):
        a, b = line.rstrip("\n").split("\t"); size[b] = int(a)
    out = collections.defaultdict(list); total = 0; gone = 0
    for p, s in size.items():
        here = os.path.join(root, p)
        if not os.path.exists(here) and not p.endswith((".remap", ".gdc")) and not p.startswith(".godot/exported"): gone += s; continue
        q = imported.get(p, p)
        if q.endswith(".import"): q = q[:-7]
        if q not in need: continue
        if q not in seen: out[os.path.dirname(q)].append((s, q)); total += s
    print("packed files that are no longer in this copy: %.1f MB; in the copy but named by nobody: %.1f MB" % (gone / 1e6, total / 1e6))
    for d, v in sorted(out.items(), key=lambda kv: -sum(x[0] for x in kv[1])):
        print("== %s  %.1f MB in %d" % (d, sum(x[0] for x in v) / 1e6, len(v)))
        for s, q in sorted(v, reverse=True)[:14]: print("     %7.2f %s" % (s / 1e6, os.path.basename(q)))
