"""loudness.py PROJECT      how loud each sound of floor two is to the ear against the hotel's own air: the loudest 125 ms, A-weighted, at the level that
body_sound.gd and hotel_sounds.gd give it. The planner's own footage says how it should be: a sole on that carpet is 5 to 12 dB over the air."""
import os
import re
import sys
import numpy as np
import scipy.signal as sg
import soundfile as sf


def a_weighted(x, sr):
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / sr)
    f2 = f ** 2
    w = 12194.0 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194.0 ** 2) + 1e-30) * 10 ** 0.1
    return np.fft.irfft(np.fft.rfft(x) * w, n)


def fast(path_or_x, sr=None, window=0.125):
    """The loudest and the usual 125 ms (dBFS, A-weighted)."""
    if sr is None:
        x, sr = sf.read(path_or_x, always_2d=True)
        x = x.mean(1)
    else:
        x = path_or_x
    x = np.concatenate([np.zeros(int(0.3 * sr)), x, np.zeros(int(0.3 * sr))])
    y = a_weighted(x, sr) ** 2
    k = max(1, int(window * sr))
    e = np.convolve(y, np.ones(k) / k, "same")[::k // 8]
    return 10 * np.log10(e.max() + 1e-12), 10 * np.log10(np.median(e[int(0.3 * 8 / window):-int(0.3 * 8 / window) or None]) + 1e-12)


if __name__ == "__main__":
    ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
    BODY, SOUNDS, FOLEY = ROOT + "/assets/audio/body/", ROOT + "/assets/floor_two_hotel/sound/", ROOT + "/assets/audio/foley/"
    code = "".join(open(f"{ROOT}/scripts/world/{n}.gd", encoding="utf-8").read() for n in ("body_sound", "hotel_sounds"))

    def level(name):
        """A level of the game: one number, or two for walking and running, rested and out of breath."""
        found = [float(q) for q in re.search(rf"const {name} := (?:Vector2\()?([-\d., ]+)", code).group(1).split(",")]
        return found if len(found) > 1 else found * 2

    beds = {k: fast(f"{SOUNDS}air_{k}.wav")[1] + float(re.search(rf'"air_{k}": ([-\d.]+)', code).group(1)) for k in ("corridor", "hall", "well", "room")}
    print("the air (dBA):", "  ".join(f"{k} {v:.1f}" for k, v in beds.items()))

    def show(name, folder, start, gain, against="corridor"):
        v = np.array([fast(folder + f)[0] for f in sorted(os.listdir(folder)) if f.startswith(start) and f.endswith(".wav")]) + gain
        print(f"{name:34s} {v.mean():6.1f} dBA  {v.mean() - beds[against]:+5.1f} over the air of the {against}  ({len(v)} takes, {v.min() - beds[against]:+.1f} to {v.max() - beds[against]:+.1f})")

    out, softer = level("BREATH_DB"), level("IN_IS_SOFTER")[0]
    show("breath at rest, in", BODY, "breath_in_calm", out[0] + softer)
    show("breath at rest, out", BODY, "breath_out_calm", out[0])
    show("breath after a run, in", BODY, "breath_in_hard", out[1] + softer)
    show("breath after a run, out", BODY, "breath_out_hard", out[1])
    show("breath caught at a blow", BODY, "breath_caught", level("CAUGHT_DB")[0])
    for k, way in enumerate(("walking", "running")):
        show(f"cloth, {way}", BODY, "cloth", level("CLOTH_DB")[k])
        show(f"sole on the carpet, {way}", SOUNDS, "carpet_" + way[:4].replace("runn", "run"), level("CARPET_DB")[k])
        show(f"sole on the room's wood, {way}", FOLEY, "carpet_step", level("WOOD_DB")[k], "room")
    show("hand on the camera", BODY, "grip", level("GRIP_DB")[0])
    # Unlike the rest it has a place: 1.6 m from the pane it has its own level, nearer it is louder, and being placed takes 3 dB (measured in the game's mix).
    rain = fast(SOUNDS + "rain_pane.wav")[1] + level("RAIN_DB")[0] - 3.0
    print("drops on the pane: " + "  ".join(f"at {m} m {rain + 20 * np.log10(1.6 / m) - beds['room']:+.1f}" for m in (1.0, 2.0, 3.5)) + " over the air of the room")
