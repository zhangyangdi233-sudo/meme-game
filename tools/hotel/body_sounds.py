"""body_sounds.py OUT_DIR BREATH.ogg CLIPS_DIR [RIDE_BREATH.wav]     what the one who films sounds like: their breath and their soles on the hotel's carpet.

The breath is a girl's: one recording of a teenager who breathes and sighs (Freesound 218309 by SpliceSound, CC0 1.0), cut into single breaths, the hum
of her room taken away. The soles are the planner's own, from their clips of the real hotel (IMG_6593, IMG_6597): a soft brush of a tenth of a second,
as strong in every octave, hardly louder than the ventilation. What the ventilation hides below 400 Hz, the pile giving way, is put back by the numbers
measured there. Every file is as loud to the ear (its loudest 125 ms have -20 dBFS, A-weighted): the game knows how loud each of them is.
Cloth and grip are older and stay as they are: only the game plays them more softly.
"""
import os
import sys

import numpy as np
import scipy.signal as sg
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from loudness import fast

SR = 48000
LOUD = -20.0
OUT, BREATH, CLIPS = sys.argv[1:4]

# Seconds in the recording: from, to, how long it fades in and out. A breath in is cut short where the camera's lungs have no more time for it.
QUIET_IN_HER_ROOM = [(1.70, 2.35), (4.80, 5.50), (16.40, 16.90), (21.90, 22.60)]
BREATHS = {
    "breath_in_calm": [(2.44, 3.12, 0.10, 0.20), (5.94, 6.42, 0.08, 0.18), (9.30, 10.18, 0.16, 0.25)],
    "breath_out_calm": [(0.47, 1.40, 0.012, 0.45), (3.83, 4.75, 0.012, 0.30), (7.41, 8.26, 0.012, 0.30), (10.71, 11.55, 0.012, 0.30)],
    "breath_in_hard": [(18.06, 18.90, 0.06, 0.20), (23.07, 23.92, 0.05, 0.18), (27.50, 28.24, 0.06, 0.18)],
    "breath_out_hard": [(14.68, 15.75, 0.008, 0.62), (19.64, 20.72, 0.008, 0.62), (24.33, 25.40, 0.008, 0.66), (28.77, 29.70, 0.008, 0.40)],
    "breath_caught": [(23.09, 23.43, 0.018, 0.05), (18.08, 18.40, 0.018, 0.05), (13.44, 13.80, 0.018, 0.05)],
}
# The soles: clip, from, to; and where that clip has nothing but the hotel's air.
SOLES = [("6597", 0.515, 0.665), ("6597", 1.195, 1.335), ("6597", 1.900, 2.030), ("6597", 2.265, 2.425), ("6597", 2.605, 2.745),
         ("6593", 2.010, 2.170), ("6593", 2.615, 2.790), ("6593", 3.215, 3.385)]
AIR_OF = {"6597": (0.68, 0.80), "6593": (2.36, 2.60)}
# The pile giving way under the sole, against the brush (dB): the octaves that the ventilation hides, walking and running.
GIVES = {"walk": [(55, 125, 0.060, -8.5), (125, 420, 0.050, -5.5)], "run": [(50, 120, 0.065, -1.0), (120, 420, 0.055, -2.5)]}


def rng(name):
    return np.random.default_rng(list(name.encode()))


def load(path):
    x, sr = sf.read(path, always_2d=True)
    x = x.mean(1)
    return x if sr == SR else sg.resample_poly(x, SR, sr)


def part(x, a, b):
    return x[int(a * SR):int(b * SR)].copy()


def without(x, quiet, low, n=1024, more=1.6):
    """`x` without the steady noise that `quiet` holds, and nothing below `low` Hz."""
    window = dict(fs=SR, nperseg=n, noverlap=n - n // 8, window="hann")
    print_ = np.mean([np.mean(np.abs(sg.stft(q, **window)[2]) ** 2, 1) for q in quiet], 0)[:, None]
    f, _, Z = sg.stft(np.pad(x, n), **window)
    share = np.maximum(0.0, 1.0 - more * print_ / (np.abs(Z) ** 2 + 1e-20))
    share = sg.convolve2d(share, np.outer([0.25, 0.5, 0.25], np.hanning(9)[1:-1] / np.hanning(9).sum()), "same")      # no single bins that chirp
    y = sg.istft(Z * np.sqrt(share), **window)[1][n:n + len(x)]
    return sg.sosfiltfilt(sg.butter(3, low, "highpass", fs=SR, output="sos"), y)


def fades(x, begin, end):
    i, j = max(1, int(begin * SR)), max(1, int(end * SR))
    x = x.copy()
    x[:i] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(i) / i)
    x[-j:] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(j) / j)
    return x


def save(name, x):
    x = x * 10 ** ((LOUD - fast(x, SR)[0]) / 20)
    top = np.abs(x).max()
    assert top < 0.98, (name, top)
    os.makedirs(OUT, exist_ok=True)
    sf.write(os.path.join(OUT, name + ".wav"), x, SR, subtype="PCM_16")
    print(f"{name:20s} {len(x) / SR:.2f} s  peak {20 * np.log10(top):.1f} dBFS", flush=True)


def puff(lo, hi, seconds, r, n):
    """Soft noise between two pitches that comes within a fiftieth of a second and is gone after `seconds`."""
    t = np.arange(n) / SR
    rise = 0.020
    shape = np.where(t < rise, 0.5 - 0.5 * np.cos(np.pi * t / rise), np.exp(-np.maximum(t - rise, 0.0) / (0.45 * seconds)))
    x = sg.sosfiltfilt(sg.butter(2, [lo, hi], "bandpass", fs=SR, output="sos"), r.standard_normal(n + SR))[SR // 2:SR // 2 + n]
    return x * shape


def lighter(x):
    """A breath without the weight of a grown chest: what is below 450 Hz stands back, and so does the faint whistle of her room above 6 kHz."""
    low = sg.sosfiltfilt(sg.butter(1, 450, "lowpass", fs=SR, output="sos"), x)
    return sg.sosfiltfilt(sg.butter(2, 7000, "lowpass", fs=SR, output="sos"), x - 0.5 * low)


her = load(BREATH)
her_room = [part(her, a, b) for a, b in QUIET_IN_HER_ROOM]
breaths = {}
for name, cuts in BREATHS.items():
    for k, (a, b, begin, end) in enumerate(cuts):
        around = lighter(without(part(her, a - 0.1, b + 0.1), her_room, 260))
        breaths[f"{name}_{k + 1}"] = fades(around[int(0.1 * SR):-int(0.1 * SR)], begin, end)
        save(f"{name}_{k + 1}", breaths[f"{name}_{k + 1}"])

clips = {name: load(os.path.join(CLIPS, name + ".wav")) for name in AIR_OF}
for way, gives in GIVES.items():
    for k, (clip, a, b) in enumerate(SOLES):
        r = rng(f"sole {way} {k}")
        x = without(part(clips[clip], a - 0.06, b + 0.10), [part(clips[clip], *AIR_OF[clip])], 380, 512, 1.3)
        x = fades(x[int(0.04 * SR):], 0.022, 0.09)
        x = sg.sosfilt(sg.butter(1, 6500, "lowpass", fs=SR, output="sos"), x)                      # the ear is higher up than the phone was: a little less hiss
        n = int(0.26 * SR)
        x = np.pad(x, (0, max(0, n - len(x))))[:n]
        top = int(np.argmax(np.convolve(x ** 2, np.ones(1440), "same")))                           # only the brush itself, no air before and after it
        t = (np.arange(n) - top) / SR
        x *= np.where(t < -0.025, np.clip(1.0 + (t + 0.025) / 0.045, 0.0, 1.0) ** 2, np.exp(-np.maximum(t - 0.035, 0.0) / 0.040))
        strong = np.sqrt(np.mean(np.sort(x ** 2)[-int(0.06 * SR):]))
        lands = max(0, top - int(0.022 * SR))                                                      # the weight comes with the brush, not before it
        for lo, hi, seconds, level in gives:
            p = np.roll(puff(lo, hi, seconds, r, n), lands) * (np.arange(n) >= lands)
            x = x + p * strong * 10 ** (level / 20) / np.sqrt(np.mean(np.sort(p ** 2)[-int(0.06 * SR):]))
        save(f"carpet_{way}_{k + 1}", fades(x, 0.004, 0.05))

if len(sys.argv) > 4:                                              # the breath in the dark elevator: in and out at the moments that its pictures were made for
    old, sr = sf.read(sys.argv[4], always_2d=True)
    new = np.zeros(len(old))
    level = 10 ** ((fast(old.mean(1), sr)[0] - 3.0 - LOUD) / 20)
    for name, at, gain in (("breath_in_hard_3", 0.09, 0.62), ("breath_out_hard_4", 1.63, 1.0)):
        x = breaths[name]
        x = x * 10 ** ((LOUD - fast(x, SR)[0]) / 20) * level * gain
        x = x if sr == SR else sg.resample_poly(x, sr, SR)
        i = int(at * sr)
        new[i:i + len(x)] += x[:len(new) - i]
    sf.write(os.path.join(OUT, "sound_breath.wav"), np.repeat(new[:, None], old.shape[1], 1), sr, subtype="PCM_16")
    print("sound_breath.wav", old.shape, sr)
