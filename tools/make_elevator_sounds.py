"""Superseded 2026-12-16 by tools/cut_dream_sounds.py: running this would overwrite the recorded sounds.

Synthesises the elevator's four sounds (no recordings): python tools/make_elevator_sounds.py"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/audio/sfx"
random = np.random.default_rng(20261215)


def clock(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def save(name, sound, peak=0.8):
    sound = sound / np.max(np.abs(sound)) * peak
    with wave.open(str(OUT / name), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())


def noise(count, low, high, slope=0.0):
    """Noise between two frequencies; its ends meet, so it loops."""
    spectrum = np.fft.rfft(random.standard_normal(count))
    f = np.fft.rfftfreq(count, 1 / RATE)
    shape = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4) * np.maximum(f, 20) ** slope
    out = np.fft.irfft(spectrum * shape, count)
    return out / np.std(out)


# The arrival chime: one struck bar, a soft attack, the upper partials dying first.
t = clock(2.4)
ding = sum(a * np.exp(-t / d) * np.sin(2 * np.pi * 987.8 * r * t) for r, a, d in ((1, 1, 0.62), (2.002, 0.34, 0.36), (3.01, 0.16, 0.2), (5.43, 0.06, 0.07)))
save("elevator_ding.wav", ding * np.minimum(t / 0.004, 1) * np.minimum((2.4 - t) / 0.2, 1), 0.7)

# The doors: rollers in their track, and the soft bump as the panels meet.
t = clock(2.6)
speed = np.clip(np.sin(np.pi * np.clip(t / 2.2, 0, 1)), 0, 1) ** 0.6
slide = (noise(t.size, 90, 700, -0.4) * 0.5 + noise(t.size, 1400, 4200) * 0.07) * speed * (1 + 0.25 * np.sin(2 * np.pi * 11 * t))
after = np.maximum(t - 2.2, 0)
bump = (t >= 2.2) * np.exp(-after / 0.07) * (np.sin(2 * np.pi * 62 * after) * 2.2 + noise(t.size, 60, 500) * 0.5)
save("elevator_doors.wav", slide + bump)

# The ride: the motor's hum on whole cycles and the shaft's air, four seconds that loop.
t = clock(4.0)
hum = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in ((50, 1, 0), (100, 0.6, 1.1), (150, 0.25, 0.4), (300, 0.08, 2.0)))
save("elevator_ride_loop.wav", hum * (1 + 0.12 * np.sin(2 * np.pi * 1.25 * t)) + noise(t.size, 40, 260, -0.5) * 0.45, 0.6)

# The hidden button coming up: a relay's click, then a thin tone that swells.
t = clock(1.1)
click = np.exp(-t / 0.006) * noise(t.size, 900, 6000) + np.exp(-np.maximum(t - 0.05, 0) / 0.012) * (t > 0.05) * noise(t.size, 300, 2400) * 0.6
tone = np.sin(2 * np.pi * 246.9 * t) * 0.35 * np.sin(np.pi * np.clip(t / 1.1, 0, 1)) ** 2
save("elevator_button.wav", click + tone, 0.7)
