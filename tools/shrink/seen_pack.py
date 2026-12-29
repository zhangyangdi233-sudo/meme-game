"""seen_pack.py DIR W H   the pages that say which lamps a place sees, as tiles: every different piece of 9 x 9 texels once, and a map that says which piece lies where. Nothing is lost: checked texel by texel, with the neighbours"""
import sys, numpy as np
D, T, ROW = sys.argv[1], 8, 455
table = [l.split("\t") for l in open(D + "/table.tsv").read().split("\n") if l]
table.sort(key=lambda r: int(r[1].rsplit("_", 1)[1][:-4])); pages = []
for r in table:
    w, h = int(r[3]), int(r[4]); a = np.fromfile("%s/%s.bin" % (D, r[0]), np.uint8).reshape(h, w, 2); pages.append(a[..., 0].astype(np.uint16) | a[..., 1].astype(np.uint16) << 8)
cut = []
for v in pages:
    p = np.pad(v, ((0, 1), (0, 1)), mode="edge"); cut.append(np.lib.stride_tricks.sliding_window_view(p, (T + 1, T + 1))[::T, ::T].reshape(-1, (T + 1) ** 2))
cut = np.concatenate(cut); key = np.ascontiguousarray(cut).view(np.dtype((np.void, cut.shape[1] * 2))).ravel()
_, first, back = np.unique(key, return_index=True, return_inverse=True)
order = np.argsort(first); rank = np.empty_like(order); rank[order] = np.arange(len(order)); where = rank[back.ravel()]; tiles = cut[first[order]]		# in the order they are met: neighbours stay near each other
n = len(tiles); rows = (n + ROW - 1) // ROW; atlas = np.zeros((rows * (T + 1), 4096), np.uint16)
for y in range(rows):
    some = tiles[y * ROW:(y + 1) * ROW].reshape(-1, T + 1, T + 1); atlas[y * (T + 1):(y + 1) * (T + 1), :len(some) * (T + 1)] = some.transpose(1, 0, 2).reshape(T + 1, -1)
h, w = pages[0].shape; where = where.reshape(len(pages) * h // T, w // T).astype(np.uint32)
rng = np.random.default_rng(1); bad = 0			# read it as the shader does, everywhere
for k, v in enumerate(pages):
    y, x = np.mgrid[0:h, 0:w]; n_ = where[k * (h // T) + (y >> 3), x >> 3]; ax = n_ % ROW * (T + 1) + (x & 7); ay = n_ // ROW * (T + 1) + (y & 7)
    for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)): bad += int((atlas[ay + dy, ax + dx] != v[np.minimum(y + dy, h - 1), np.minimum(x + dx, w - 1)]).sum())
assert bad == 0 and atlas.shape[0] <= 16384 and where.shape[0] <= 16384, (bad, atlas.shape, where.shape)
np.stack([atlas & 255, atlas >> 8], axis=2).astype(np.uint8).tofile(D + "/tiles.raw"); where.astype("<u4").tofile(D + "/where.raw")
open(D + "/size.txt", "w").write("%d %d %d %d" % (4096, atlas.shape[0], where.shape[1], where.shape[0]))
print(D, n, "tiles; atlas 4096x%d %.1f MB, map %dx%d %.1f MB; every texel and its three neighbours read back the same" % (atlas.shape[0], atlas.nbytes / 2**20, where.shape[1], where.shape[0], where.nbytes / 2**20))
