#!/usr/bin/env python3
"""Writes the title theme, all synthesised here (D-1556): a tanpura-like drone, a slow string swell, low drums and a
small bell tune in D. Usage: python3 tools/audio/royal_theme.py  → game/audio/royal_theme.wav (needs numpy).
The game ships it as Ogg: ffmpeg -i game/audio/royal_theme.wav -c:a libvorbis -q:a 4 game/audio/royal_theme.ogg"""
import os, wave
import numpy as np

SR, LEN = 32000, 24.0
n = int(SR * LEN)
t = np.arange(n) / SR
out = np.zeros((n, 2))
rng = np.random.default_rng(317)
hz = lambda semis: 146.83 * 2 ** (semis / 12.0)          # from D3


def add(at, sig, pan=0.0, gain=1.0):
    i = int(at * SR)
    m = min(len(sig), n - i)
    if m > 0:
        out[i:i + m, 0] += sig[:m] * gain * np.sqrt(0.5 * (1 - pan))
        out[i:i + m, 1] += sig[:m] * gain * np.sqrt(0.5 * (1 + pan))


def pluck(f, secs, bright):                               # a jivari string: upper partials bloom, then fade
    x = np.arange(int(SR * secs)) / SR
    s = sum(np.sin(2 * np.pi * f * h * (1 + 0.00005 * h * h) * x + h) / h ** 0.9
            * np.exp(-x * (0.7 + 0.25 * h)) * (1 + bright * np.sin(np.pi * np.minimum(x * 1.4, 1)) * (h > 3)) for h in range(1, 13))
    return s * np.minimum(x * 200, 1)


for r in range(9):                                        # Pa Sa Sa Sa(low), over and over
    for j, semi in enumerate((-5, 0, 0, -12)):
        add(r * 2.7 + j * 0.66, pluck(hz(semi), 4.2, 1.1), -0.5 + j * 0.33, 0.055)

swell = np.clip(t / 5.0, 0, 1) ** 1.5 * np.clip((LEN - t) / 5.0, 0, 1)
chords = [(0, 7, 12, 16), (0, 7, 14, 19), (-4, 3, 8, 15), (-2, 5, 14, 17), (0, 7, 12, 19), (0, 7, 16, 24)]
for c, ch in enumerate(chords):
    x = np.arange(int(SR * 5.6)) / SR
    env = np.sin(np.pi * np.clip(x / 5.6, 0, 1)) ** 0.7
    for semi in ch:
        for d in (-0.35, 0.0, 0.4):                       # three slightly detuned players a side
            f = hz(semi) * 2 ** (d / 100 * 8 / 12)
            vib = 0.0035 * np.sin(2 * np.pi * (5.1 + d) * x) * np.minimum(x, 1)
            ph = 2 * np.pi * f * (x + np.cumsum(vib) / SR)
            s = sum(np.sin(ph * h + d * h) / h ** 1.5 for h in range(1, 8)) * env
            seg = swell[int(c * 4 * SR):int(c * 4 * SR) + len(s)]
            s[:len(seg)] *= seg
            add(c * 4.0, s, d * 1.6, 0.03)

for at, g in ((3.9, 0.7), (4.35, 0.35), (4.6, 1.0), (8.0, 0.7), (12.0, 0.8), (12.45, 0.35), (12.7, 0.6), (16.0, 0.9), (20.0, 0.7)):
    x = np.arange(int(SR * 2.2)) / SR                     # a big soft drum
    add(at, (np.sin(2 * np.pi * (52 * x + 16 * (1 - np.exp(-x * 18)) / 18 * 4)) * np.exp(-x * 2.6)
             + rng.normal(size=len(x)) * np.exp(-x * 60) * 0.12), 0.0, 0.42 * g)

tune = [(4.6, 24), (5.6, 28), (6.1, 31), (7.0, 36), (8.6, 35), (9.1, 31), (10.0, 28), (12.7, 31), (13.6, 35), (14.1, 36), (15.2, 40), (16.6, 38), (17.1, 36), (18.4, 31), (20.0, 36)]
for at, semi in tune:                                     # santoor-like bells
    x = np.arange(int(SR * 3.0)) / SR
    f = hz(semi - 12)
    s = sum(np.sin(2 * np.pi * f * r * x) * a * np.exp(-x * d) for r, a, d in ((1, 1, 2.0), (2.003, 0.5, 2.8), (3.01, 0.25, 4), (5.2, 0.12, 7)))
    add(at, s, 0.25 * (-1) ** semi, 0.10)
    add(at + 0.34, s, -0.4 * (-1) ** semi, 0.035)

rise = rng.normal(size=int(SR * 4.6))                     # air rising into the first drum
k = np.exp(-np.arange(400) / 60.0)
rise = np.convolve(rise, k / k.sum(), "same") * np.linspace(0, 1, len(rise)) ** 3
add(0.0, rise, 0.0, 0.5)
for d, g in ((0.031, 0.28), (0.047, 0.24), (0.083, 0.2), (0.131, 0.17), (0.211, 0.13), (0.337, 0.1), (0.53, 0.07)):   # a stone hall
    i = int(d * SR)
    wet = np.zeros_like(out)
    wet[i:] = out[:-i, ::-1] * g
    out += wet
out *= (np.clip(t / 0.4, 0, 1) * np.clip((LEN - t) / 2.5, 0, 1))[:, None]
out = np.tanh(out / np.abs(out).max() * 1.4) * 0.8
path = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "game", "audio", "royal_theme.wav")
with wave.open(path, "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((out * 32767).astype("<i2").tobytes())
print(path, "%.0f KB" % (os.path.getsize(path) / 1024), "peak %.2f" % np.abs(out).max(), "rms by 4 s", [round(float(np.sqrt((out[i * 4 * SR:(i + 1) * 4 * SR] ** 2).mean())), 3) for i in range(6)])
