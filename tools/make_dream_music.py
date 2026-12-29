"""Makes the dream passage's music loop out of the user's own recording.

usage: make_dream_music.py <梦核音色实验.wav> <project folder>
The piece is four phrases of 4.8 s and a tail that rings on for 7 s. It is laid down twice: first as it is, then with the
tail of the round before under its first phrases. The second round is what loops (`DreamSound.MUSIC_BACK_TO`), so nothing
is cut off where it starts again.
"""
import struct
import sys
import wave

import numpy as np

ROUND = 19.2
data = open(sys.argv[1], "rb").read()
at = data.find(b"fmt ")
channels, rate = struct.unpack("<HI", data[at + 10 : at + 16])
assert channels == 2 and struct.unpack("<H", data[at + 22 : at + 24])[0] == 24
at = data.find(b"data")
size = struct.unpack("<I", data[at + 4 : at + 8])[0]
raw = np.frombuffer(data[at + 8 : at + 8 + size - size % 6], np.uint8).reshape(-1, 2, 3).astype(np.int32)
x = ((raw[..., 0] | raw[..., 1] << 8 | raw[..., 2] << 16) << 8 >> 8) / 8388608.0
n = round(ROUND * rate)
x[:200] *= np.linspace(0, 1, 200)[:, None]
again = x[:n].copy()
tail = x[n : 2 * n]
again[: len(tail)] += tail
y = np.concatenate([x[:n], again])
y *= 0.84 / np.abs(y).max()
out = wave.open(sys.argv[2] + "/assets/audio/dream/music_loop.wav", "wb")
out.setnchannels(2)
out.setsampwidth(2)
out.setframerate(rate)
out.writeframes((y * 32767).round().astype("<i2").tobytes())
out.close()
print("loops from sample", n, "of", len(y), "rms", round(20 * np.log10(np.sqrt((y**2).mean())), 1), "dB; step at the seam", np.abs(y[n] - y[-1]).max().round(4))
