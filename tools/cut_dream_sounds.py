"""Cuts the CC0 recordings behind the dream passage and the elevator into game sounds.

usage: cut_dream_sounds.py <folder with the recordings as <key>.wav, 48 kHz> <project folder>
The keys and where each recording comes from are listed in assets/audio/dream/SOURCE.md.
Only drone, air and tube are made here from scratch: they are the hum the user asked to keep.
"""
import sys, wave
import numpy as np

SRC, ROOT = sys.argv[1], sys.argv[2]
OUT, SFX = ROOT + "/assets/audio/dream/", ROOT + "/assets/audio/sfx/"
R = 48000
rng = np.random.default_rng(7)
cache = {}


def src(key, a=0.0, b=None):
    if key not in cache:
        w = wave.open(f"{SRC}/{key}.wav")
        assert w.getframerate() == R, key
        cache[key] = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()).mean(1) / 32768
    x = cache[key]
    return x[int(a * R):None if b is None else int(b * R)].copy()


def band(x, lo=0.0, hi=0.0, order=4):
    pad = np.concatenate([x, np.zeros(R // 4)])
    f = np.fft.rfftfreq(len(pad), 1 / R)
    g = np.ones(len(f))
    if lo:
        g *= (f / lo) ** order / (1 + (f / lo) ** order)
    if hi:
        g /= 1 + (f / hi) ** order
    return np.fft.irfft(np.fft.rfft(pad) * g, len(pad))[: len(x)]


def clean(x, quiet, over=2.0, floor=0.06):
    """Takes the tape hiss out: what `quiet` holds in each band is drawn down."""
    n, h = 1024, 256
    win = np.hanning(n + 1)[:n]
    spec = lambda s: np.array([np.fft.rfft(s[i:i + n] * win) for i in range(0, len(s) - n, h)])
    noise = np.sqrt((np.abs(spec(quiet)) ** 2).mean(0))
    p = np.concatenate([np.zeros(n), x, np.zeros(n)])
    s = spec(p)
    m = np.abs(s)
    g = np.clip(1 - over * noise / (m + 1e-9), floor, 1)
    g = (g + np.roll(g, 1, 0) + np.roll(g, -1, 0)) / 3
    y, norm = np.zeros(len(p)), np.zeros(len(p))
    for k, i in enumerate(range(0, len(p) - n, h)):
        y[i:i + n] += np.fft.irfft(s[k] * g[k], n) * win
        norm[i:i + n] += win ** 2
    return (y / np.maximum(norm, 0.1))[n:n + len(x)]


def pitch(x, rate):
    """rate below 1: lower and longer."""
    return np.interp(np.arange(int(len(x) / rate)) * rate, np.arange(len(x)), x)


def soft(x, push=2.5):
    """Rounds off the sharp slap at the start, so the body of the step is heard."""
    return np.tanh(peak(x) * push)


def fade(x, a=0.004, b=0.06):
    x = x.copy()
    i, j = int(a * R), int(b * R)
    x[:i] *= np.linspace(0, 1, i)
    x[-j:] *= np.linspace(1, 0, j) ** 1.5
    return x


def env(n, *keys):
    return np.interp(np.arange(n) / R, [k[0] for k in keys], [k[1] for k in keys])


def add(*layers):
    """Each layer: (sound, start seconds, gain)."""
    n = max(int(t * R) + len(x) for x, t, _ in layers)
    y = np.zeros(n)
    for x, t, g in layers:
        i = int(t * R)
        y[i:i + len(x)] += x * g
    return y


def peak(x):
    return x / (np.abs(x).max() + 1e-9)


def loop(x, cross):
    n = int(cross * R)
    u = np.linspace(0, np.pi / 2, n)
    y = x[:-n].copy()
    y[:n] = x[:n] * np.sin(u) + x[-n:] * np.cos(u)
    return y


def wide(x, shift):
    return np.stack([x, np.roll(x, int(shift * R))], 1)


def save(path, x, level=0.8, rate=R):
    x = x * level / (np.abs(x).max() + 1e-9)
    if rate != R:
        k = R // rate
        x = np.stack([band(c, 0, rate * 0.42, 12)[::k] for c in x.T], 1) if x.ndim > 1 else band(x, 0, rate * 0.42, 12)[::k]
    w = wave.open(path, "wb")
    w.setnchannels(1 if x.ndim == 1 else x.shape[1])
    w.setsampwidth(2)
    w.setframerate(rate)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    w.close()
    rms = 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
    print(f"{path.split('/')[-1]:24s} {len(x) / rate:6.2f} s  rms {rms:6.1f} dB")


def onset(key, t, reach=0.09):
    """The moment the sound near `t` begins."""
    t = max(t, reach)
    x = np.abs(band(src(key, t - reach, t + reach), 500))
    return t - reach + max(0, int(np.argmax(x > x.max() * 0.35)) / R - 0.006)


# ---- the hum that stays -------------------------------------------------------------------------------------------------
T = np.arange(20 * R) / R
save(OUT + "drone_loop.wav", (np.sin(2 * np.pi * 41 * T) + 0.7 * np.sin(2 * np.pi * 41.6 * T)
     + 0.4 * np.sin(2 * np.pi * 61.7 * T + np.sin(2 * np.pi * 0.1 * T))) / 2, 0.8, 8000)


def rumble():
    f = np.fft.rfftfreq(len(T), 1 / R)
    s = np.fft.rfft(rng.standard_normal(len(T))) / (1 + (f / 110) ** 4) * (f / 30) ** 2 / (1 + (f / 30) ** 2)
    return peak(np.fft.irfft(s, len(T)))


a, b, c = rumble(), rumble(), rumble()
save(OUT + "air_loop.wav", np.stack([a * 0.4 + b * 0.6, a * 0.4 + c * 0.6], 1), 0.8, 8000)
t = np.arange(2 * R) / R
save(OUT + "tube_loop.wav", np.sign(np.sin(2 * np.pi * 100 * t + 1e-6)) * 0.5 + np.sin(2 * np.pi * 200 * t) + 0.3 * np.sin(2 * np.pi * 2400 * t), 0.5)

# ---- wind in the conifers -----------------------------------------------------------------------------------------------
trees = loop(band(src("s_treewind2", 35.0, 58.5), 120, 5200), 3.0)
save(OUT + "trees_loop.wav", wide(trees, 7.3), 0.7, 24000)

# ---- feet ---------------------------------------------------------------------------------------------------------------
hiss = src("s_tile", 17.1, 17.5)
for i, at in enumerate((19.27, 20.80, 22.31, 23.08, 23.81, 25.28, 26.04, 26.76)):
    s = onset("s_tile", at)
    x = band(clean(src("s_tile", s, s + 0.42), hiss), 90, 5200)
    save(OUT + f"step_tile_{i + 1}.wav", fade(soft(x, 2.0), 0.002, 0.16), 0.6)

hiss = src("s_puddle", 2.6, 3.0)
puddles = []
for at in (1.68, 3.41, 4.95, 6.50, 7.72, 10.14, 32.10, 33.71, 35.53, 37.80):
    s = onset("s_puddle", at, 0.14)
    puddles.append(peak(fade(band(pitch(clean(src("s_puddle", s, s + 0.46), hiss), 0.82), 70, 5600), 0.002, 0.18)))
hiss = src("s_wade", 3.05, 3.28)
wades = [peak(fade(band(clean(src("s_wade", at, at + 0.62), hiss), 160, 7000), 0.05, 0.25)) for at in (1.80, 5.60, 6.36, 11.25, 15.52, 19.05, 20.42, 24.70)]
for i in range(6):
    save(OUT + f"step_film_{i + 1}.wav", soft(add((puddles[i], 0, 1.0), (wades[(i + 3) % 8], 0.06, 0.16))), 0.6)
    save(OUT + f"step_water_{i + 1}.wav", soft(add((puddles[i + 4], 0, 0.62), (wades[i], 0.02, 0.75))), 0.6)

hiss = src("s_grass", 0.33, 0.47)
for i, at in enumerate((0.50, 1.63, 2.18, 2.78, 3.90, 4.46, 6.05, 6.62)):
    x = band(clean(src("s_grass", at, at + 0.46), hiss, 1.2, 0.15), 110, 9000)
    save(OUT + f"step_grass_{i + 1}.wav", fade(x, 0.02, 0.16), 0.6)

# ---- pieces of the first room -------------------------------------------------------------------------------------------
bricks = [onset("s_brick", t, 0.15) for t in (0.08, 3.62, 5.62, 7.92, 9.72, 11.6, 13.45, 15.3)]
for i, s in enumerate(bricks):
    # Dull and short, without the ring: a piece finding its place in a wall, not something dropped on a floor.
    save(OUT + f"shard_{i + 1}.wav", fade(band(src("s_brick", max(s, 0), s + 0.24), 150, 1500), 0.004, 0.15), 0.7)
stones = [0.2, 2.6, 4.48, 6.62]
for i, s in enumerate(stones):
    x = pitch(src("s_stone", s, s + 0.75), 1.15)
    save(OUT + f"shard_{i + 9}.wav", fade(band(x[: int(0.4 * R)], 110, 1200), 0.004, 0.28), 0.7)
save(OUT + "room_whole.wav", add((fade(band(pitch(src("s_stone", 2.58, 4.05), 0.55), 35, 1100), 0.006, 1.2), 0, 1.0),
     (fade(band(pitch(src("s_jail", 11.33, 12.1), 0.5), 30, 500), 0.003, 0.8), 0, 0.9)), 0.85)
n = int(4.8 * R)
gust = src("s_gust", 12.0, 12.0 + 4.8)
save(OUT + "gather.wav", fade(band(gust, 70, 1500) * env(n, (0, 0), (1.0, 0.25), (3.6, 1.0), (4.4, 0.85), (4.8, 0))), 0.7, 24000)
n = int(3.4 * R)
save(OUT + "away.wav", fade(band(src("s_lowwind", 10.2, 13.6), 60, 1100)[:n] * env(n, (0, 0), (0.5, 1.0), (1.4, 0.6), (3.4, 0))), 0.6, 24000)

# ---- the green ball -----------------------------------------------------------------------------------------------------
for i, at in enumerate((1.77, 5.24, 6.22, 11.40, 18.28)):
    s = onset("s_rubberball", at, 0.12)
    save(OUT + f"ball_{i + 1}.wav", fade(band(pitch(src("s_rubberball", s, s + 0.40), 0.86), 55, 2400), 0.002, 0.26), 0.7)

# ---- the lights ---------------------------------------------------------------------------------------------------------
clanks = [("s_jail", 6.47, 7.15, 0.62), ("s_jail", 11.33, 12.05, 0.58), ("s_elev_metal", 13.32, 14.4, 0.74), ("s_jail", 11.33, 12.05, 0.70)]
clicks = (1.525, 2.255, 3.075, 3.812)
hum = band(src("s_ballast", 4.0, 5.2), 90, 4200)
for i, (key, s, e, rate) in enumerate(clanks):
    clank = peak(fade(band(pitch(src(key, s, e), rate), 45, 2600), 0.002, 0.6))
    click = peak(fade(band(src("s_switch_sse", onset("s_switch_sse", clicks[i], 0.05), clicks[i] + 0.42), 200, 7500), 0.001, 0.2))
    strike = peak(hum * env(len(hum), (0, 0), (0.02, 1), (0.10, 0.1), (0.16, 0.8), (0.24, 0.15), (0.30, 0.6), (1.2, 0)))
    save(OUT + f"lamp_{i + 1}.wav", add((clank, 0.012, 1.0), (click, 0, 0.5), (strike, 0.05, 0.14)), 0.85)

# ---- the wood comes up --------------------------------------------------------------------------------------------------
n = int(2.2 * R)
u = np.linspace(0, 1, n)
warp = np.cumsum(0.65 + 0.9 * u ** 2)
wind = np.interp(warp, np.arange(5 * R), src("s_gust", 14.0, 19.0))
leaves = np.interp(warp, np.arange(5 * R), src("s_bush", 12.0, 17.0))
shape = env(n, (0, 0), (0.5, 0.10), (1.2, 0.42), (1.75, 1.0), (1.95, 0.8), (2.2, 0))
save(OUT + "rush.wav", (peak(band(wind, 60, 1400)) * 0.9 + peak(band(leaves, 900, 7000)) * 0.55) * shape, 0.85)
leaves = clean(src("s_bush", 27.2, 31.4), src("s_bush", 26.45, 27.0), 1.0, 0.15)
n = len(leaves)
t = np.arange(n) / R
save(OUT + "sway.wav", fade(band(leaves, 500, 6500) * np.exp(-t * 0.75) * (0.45 + 0.55 * np.abs(np.cos(np.pi * t / 1.15))), 0.03, 0.8), 0.6)

# ---- the elevator -------------------------------------------------------------------------------------------------------
s = onset("s_chime", 18.1, 0.2)
ding = fade(band(clean(src("s_chime", s, s + 2.9), src("s_chime", 17.4, 17.95), 1.6, 0.03), 400, 9000), 0.002, 1.2)
save(SFX + "elevator_ding.wav", ding, 0.6)
hiss = src("s_elev_sse", 4.3, 4.85)
slide = band(clean(src("s_elev_sse", 0.0, 4.9), hiss, 1.5), 55, 7000)
save(SFX + "elevator_doors.wav", fade(slide[int(0.56 * R):int(3.3 * R)], 0.02, 0.3), 0.75)
one, two = slide[int(0.58 * R):int(1.63 * R)], slide[int(2.36 * R):int(3.35 * R)]
k = int(0.10 * R)
v = np.linspace(0, np.pi / 2, k)
joined = np.concatenate([one[:-k], one[-k:] * np.cos(v) + two[:k] * np.sin(v), two[k:]])
save(OUT + "lift_doors.wav", fade(joined, 0.02, 0.3), 0.75)
ride = np.concatenate([loop(src("s_elev_tdc", 3.75, 6.95), 0.5)])
save(SFX + "elevator_ride_loop.wav", band(ride, 30, 1600), 0.6)
s = onset("s_switch_wall", 1.4, 0.2)
save(SFX + "elevator_button.wav", fade(band(clean(src("s_switch_wall", s, s + 0.4), src("s_switch_wall", s - 0.6, s - 0.15)), 120, 8000), 0.001, 0.2), 0.7)

# ---- the red water ------------------------------------------------------------------------------------------------------
n = int(3.6 * R)
flood = band(src("s_flood", 30.0, 33.6), 60, 1800) * env(n, (0, 0), (0.06, 1.0), (0.5, 0.75), (1.4, 0.22), (3.6, 0))
heave = fade(band(pitch(src("s_tub", 18.05, 19.75), 0.55), 45, 3600), 0.004, 1.2)
wash = fade(band(pitch(src("s_waderun", 3.12, 6.2), 0.72), 60, 4200), 0.01, 1.8)
thump = fade(band(pitch(src("s_jail", 6.47, 7.1), 0.36), 25, 170), 0.004, 0.8)
save(OUT + "burst.wav", add((peak(heave), 0, 1.0), (peak(flood), 0.02, 0.55), (peak(wash), 0.25, 0.55), (peak(thump), 0, 0.8)), 0.9)
gurgle = loop(band(pitch(src("s_gurgle", 0.7, 10.7), 0.74), 90, 2600), 1.5)
save(OUT + "stream_loop.wav", gurgle, 0.7, 24000)
lap = loop(band(pitch(src("s_slow", 3.0, 29.0), 0.80), 120, 4200), 3.0)
save(OUT + "pools_loop.wav", wide(lap, 11.0), 0.7, 24000)

# The music is the user's own: `make_dream_music.py`.
