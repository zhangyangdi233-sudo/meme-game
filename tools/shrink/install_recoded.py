"""install_recoded.py   puts recoded/ into w: pictures of the maze and the like in place, imported ones as a compressed .res in .godot/imported with their .import file naming that. What was there goes to out/dropped_ctex and out/dropped_recoded"""
import os, re, hashlib
R = "/tmp/aphasia_work/shrink/"; W = R + "w/"; n = [0, 0]; was = now = 0
ok = {l.split("\t")[5].strip() for i in (0, 1, 2, 3, 4, 9) for l in open(R + "out/put_%d.log" % i, errors="ignore") if l.startswith("OK\t")}
imports = {}
for d, ds, fs in os.walk(W + "assets"):
    for f in fs:
        if f.endswith(".import"):
            p = os.path.join(d, f)
            for y in re.findall(r'^path(?:\.\w+)?="(res://[^"]+\.ctex)"', open(p, encoding="utf-8").read(), re.M): imports.setdefault(y, []).append(p)
def away(p, to):
    q = R + to + p[len(W):]; os.makedirs(os.path.dirname(q), exist_ok=True); assert not os.path.exists(q), q; os.rename(p, q)
for i in range(5):
    for l in open(R + "out/put_%d.txt" % i):
        a = l.rstrip("\n").split("\t"); target, new = a[0], a[7]
        if target not in ok: print("left as it was:", target[len(W):]); continue
        assert os.path.exists(new), new
        was += os.path.getsize(target); now += os.path.getsize(new)
        if target.endswith(".res"):
            away(target, "out/dropped_recoded/"); os.rename(new, target); n[0] += 1; continue
        res = "res://" + target[len(W):]; named = imports[res]; assert len(named) == 1, (res, named); f = named[0]; t = open(f, encoding="utf-8").read()
        stem = re.sub(r"\.(bptc|s3tc)?\.?ctex$", "", os.path.basename(target)); made = ".godot/imported/" + stem + ".res"
        os.rename(new, W + made); away(target, "out/dropped_ctex/")
        head, rest = t.split("[deps]", 1); m = re.search(r'^uid="[^"]*"$', head, re.M)
        head = '[remap]\n\nimporter="texture"\ntype="ImageTexture"\n%spath="res://%s"\nmetadata={\n"vram_texture": false\n}\n\n' % (m[0] + "\n" if m else "", made)
        rest = re.sub(r"^dest_files=\[[^\]]*\]", 'dest_files=["res://%s"]' % made, rest, count=1, flags=re.M); assert made in rest
        open(f, "w", encoding="utf-8").write(head + "[deps]" + rest); source = f[:-7]
        open(W + ".godot/imported/" + stem + ".md5", "w").write('source_md5="%s"\ndest_md5="%s"\n\n' % tuple(hashlib.md5(open(x, "rb").read()).hexdigest() for x in (source, W + made))); n[1] += 1
print("%d pictures exchanged, %d imported ones now packed; %.1f MB -> %.1f MB" % (n[0], n[1], was / 1e6, now / 1e6))
