#!/usr/bin/env python3
"""The sea on the steps of the island (O-3), computed: no recording is used.   python3 tools/kv/surf.py game/kv/world/shore/surf.wav
One swell of 6.5 s, as the shader draws them: a low push, the break, water that runs up and drains off the stone. The noise is
made as a circle, so the end meets the beginning."""
import sys, wave
import numpy as np

R, LONG = 15600, 6.5
n = int(R * LONG)
rng = np.random.default_rng(7)
x = np.arange(n) / R
hz = np.fft.rfftfreq(n, 1 / R)


def noise(lo, hi, tilt=0.0):
    s = np.fft.rfft(rng.standard_normal(n))
    g = 1 / (1 + (lo / np.maximum(hz, 1)) ** 4) / (1 + (hz / hi) ** 4) * np.maximum(hz, 40) ** tilt
    y = np.fft.irfft(s * g, n)
    return y / np.std(y)


def swell(at, up, down):
    """0 … 1, up within `up` s, gone again after about `down` s, round the circle."""
    d = (x - at) % LONG
    return np.where(d < up, np.sin(np.minimum(d / up, 1) * np.pi / 2) ** 2, np.exp(-(d - up) / down))


y = 0.16 * noise(60, 420, -0.5) + 0.045 * noise(400, 2600, -0.4)
for at, k in ((1.0, 1.0),):
    y += k * 0.62 * swell(at, 0.9, 1.0) * noise(45, 240, -0.4)                       # it stands up and falls
    y += k * 0.50 * swell(at + 0.55, 0.35, 0.95) * noise(300, 2400, -0.5)            # breaks
    y += k * 0.30 * swell(at + 0.85, 0.7, 1.3) * noise(1500, 6500, -0.3)             # runs up
    drain = swell(at + 2.4, 1.0, 0.9)
    grain = np.abs(noise(9, 34)) ** 1.6
    y += k * 0.085 * drain * grain * noise(1800, 5200)                               # and off the stones again, in trickles
y = np.tanh(y * 0.55)
y *= 0.80 / np.max(np.abs(y))
with wave.open(sys.argv[1], "wb") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(R)
    f.writeframes((y * 32767).astype("<i2").tobytes())
print("%.1f s, rms %.3f" % (LONG, np.sqrt(np.mean(y ** 2))))
