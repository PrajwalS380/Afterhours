#!/usr/bin/env python3
"""The voices of the guns, computed: no recording is used.   python3 tools/kv/shots.py game/kv/things/shots
One shot is made of what really happens, one after another: the pressure wave at the muzzle, torn gas, the crack of a ball
faster than sound, the weight in the chest, the lock slamming back and forth. Then the lane answers (tail_*). Far away only
the low part is left, and the crack comes first (far_*)."""
import sys, wave, pathlib
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

R = 32000
OUT = pathlib.Path(sys.argv[1])
rng = np.random.default_rng(1)

# width of the pressure wave ms, how bright, how much chest, Hz of the chest, s the gas roars, faster than sound, lock back / forward ms (0: none), weight of the lock
GUNS = {
    "revolver": (0.55, 0.62, 0.95, 74, 0.060, 0.0, 0, 0, 0.0), "vesper": (0.34, 0.80, 0.60, 104, 0.036, 0.25, 9, 36, 0.35),
    "khatmal": (0.26, 0.95, 0.42, 128, 0.024, 0.0, 7, 30, 0.45), "bagula": (0.34, 0.78, 0.58, 98, 0.032, 0.0, 11, 44, 0.60),
    "kestrel": (0.38, 1.00, 0.72, 88, 0.042, 0.9, 10, 42, 0.45), "shikra": (0.58, 0.78, 1.00, 68, 0.056, 0.8, 14, 55, 0.70),
    "winch": (0.62, 0.82, 1.05, 62, 0.054, 0.9, 15, 62, 0.95), "longshot": (0.66, 0.90, 1.00, 64, 0.075, 1.0, 14, 60, 0.45),
    "rifle": (0.74, 0.92, 1.05, 60, 0.090, 1.0, 0, 0, 0.0), "longeye": (0.74, 0.92, 1.05, 60, 0.090, 1.0, 0, 0, 0.0),
    "shotgun": (1.15, 0.55, 1.25, 52, 0.105, 0.0, 0, 0, 0.0), "breaker": (1.05, 0.60, 1.18, 55, 0.095, 0.0, 0, 0, 0.0)}
AUTO = ("khatmal", "bagula", "kestrel", "shikra", "winch")


def t(s): return np.arange(int(R * s)) / R
def noise(n): return rng.standard_normal(n)
def band(x, lo, hi, o=2):
    if lo: x = sosfilt(butter(o, lo, "high", fs=R, output="sos"), x)
    if hi: x = sosfilt(butter(o, min(hi, R * 0.48), "low", fs=R, output="sos"), x)
    return x
def norm(x, to=0.97): return x * to / np.max(np.abs(x))
def add(a, b, at, k=1.0):
    i = int(at * R); n = min(len(b), len(a) - i)
    if n > 0: a[i:i + n] += b[:n] * k


def metal(s, low, high, n, dull=1.0):
    """Two pieces of steel: many partials that fit to nothing, each gone at once, and the scrape of it."""
    x = t(s); y = np.zeros_like(x)
    for f in np.exp(rng.uniform(np.log(low), np.log(high), n)):
        y += rng.uniform(0.3, 1) * np.sin(2 * np.pi * f * x * (1 + 0.004 * rng.standard_normal()) + rng.uniform(0, 6.28)) * np.exp(-x * rng.uniform(90, 230) * dull)
    y = y / n ** 0.5 + 0.9 * band(noise(len(x)), low * 0.7, high * 1.3) * np.exp(-x * 170 * dull)
    return y * np.minimum(x / 0.0004, 1)


def head(kind, long_=0.42):
    w, bright, chest, hz, roar, fast, back, fore, lock = GUNS[kind]
    x = t(long_); y = np.zeros_like(x)
    tau = w / 1000 * rng.uniform(0.94, 1.06)
    y += 2.4 * (1 - x / tau) * np.exp(-x / tau)                                     # the wave: up at once, below nothing, back
    y += 2.0 * bright * band(noise(len(x)), 1600, 12500) * np.exp(-x / 0.0055)      # torn air
    y += 1.5 * band(noise(len(x)), 320, 3800) * np.exp(-x / (roar * 0.42))          # the gas
    y += 1.25 * chest * band(noise(len(x)), 70, 520) * np.exp(-x / roar) * np.minimum(x / 0.002, 1)
    f = hz * (1 + 1.5 * np.exp(-x * 42))
    y += 1.7 * chest * np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x / (roar * 1.15)) * np.minimum(x / 0.0012, 1)
    if fast:                                                                         # the ball's own crack, and the wall it comes back from
        n = t(0.02); s = 0.00022
        c = np.where(n < 2 * s, 1 - n / s, 0) + 0.5 * band(noise(len(n)), 2500, 13000) * np.exp(-n / 0.003)
        add(y, c, 0.0016, 1.5 * fast); add(y, band(c, 900, 7000), 0.0205 + rng.uniform(-0.002, 0.002), 0.50 * fast)
    for d, k in ((0.0062, 0.5), (0.0118, 0.36), (0.0189, 0.30), (0.0272, 0.22), (0.0391, 0.18)):      # ground, wall, wall
        j = d * rng.uniform(0.96, 1.05); g = band(y.copy(), 150, 5200 - 60000 * d)
        add(y, g[:int(0.10 * R)], j, k * 0.55)
    y = np.tanh(y * 1.15)                                                           # an ear, and a phone, give in
    if lock:
        add(y, metal(0.07, 700, 5200, 11), back / 1000 * rng.uniform(0.95, 1.05), 0.30 * lock)
        add(y, metal(0.09, 420, 4300, 13), fore / 1000 * rng.uniform(0.97, 1.03), 0.42 * lock)
    return norm(y * np.minimum(1, (long_ - x) / 0.09))


def room(s, low_s, high_s, slaps):
    """What a wet lane between brick walls does to a bang: the walls 6 m apart, then all of it, then the harbour."""
    x = t(s); y = np.zeros_like(x)
    for lo, hi, dec in ((60, 260, low_s), (260, 900, (low_s + high_s) / 2), (900, 2600, high_s), (2600, 7000, high_s * 0.55)):
        y += band(noise(len(x)), lo, hi) * np.exp(-6.9 * x / dec) * {60: 1.5, 260: 1.15, 900: 0.75, 2600: 0.34}[lo]
    y *= np.minimum(x / 0.030, 1)
    for k in range(9):
        i = int(R * (0.018 * (k + 1) + rng.uniform(-0.002, 0.002))); y[i:i + 60] += noise(60) * 2.2 * 0.72 ** k
    for at, k, hi in slaps:                                                          # one far wall answers by itself
        n = int(0.09 * R); i = int(at * R)
        if i + n < len(y): y[i:i + n] += band(noise(n), 90, hi) * np.exp(-t(0.09)[:n] / 0.028) * k
    return y


def tail(kind, s, low_s, high_s, slaps):
    y = fftconvolve(head(kind, 0.3)[:int(0.12 * R)], room(s, low_s, high_s, slaps))[:int(s * R)]
    x = t(s)
    return norm(y * np.minimum(1, (s - x) / 0.35), 0.9)


def far(kind, s):
    w, bright, chest, hz, roar, fast, *_ = GUNS[kind]
    y = np.zeros(int(s * R)); h = head(kind, 0.4)
    if fast: add(y, band(h[:int(0.03 * R)], 900, 6500), 0.0, 0.55 * fast)
    boom = band(h, 45, 620, 1); add(y, boom, 0.075 if fast else 0.0, 1.0)
    y += 0.85 * norm(fftconvolve(y, band(room(s, 1.7, 0.7, [(0.24, 1.6, 700), (0.47, 1.1, 480), (0.83, 0.8, 330)]), 40, 1500, 1))[:len(y)]) * np.max(np.abs(y))
    x = t(s)
    return norm(y * np.minimum(1, (s - x) / 0.5), 0.9)


def hands(what):
    """What the hands do. Every family has its own iron."""
    y = np.zeros(int(0.42 * R)); scrape = lambda s, lo, hi: band(noise(int(s * R)), lo, hi) * np.hanning(int(s * R))
    m = lambda *a: metal(*a)
    if what == "mag_open": add(y, m(0.05, 1300, 6000, 9), 0.0, 0.7); add(y, scrape(0.13, 900, 5200), 0.03, 0.28); add(y, m(0.06, 500, 3000, 9), 0.15, 0.5)
    if what == "mag_round": add(y, scrape(0.10, 700, 4800), 0.0, 0.35); add(y, m(0.09, 380, 3600, 13), 0.10, 1.0); add(y, band(noise(int(.05 * R)), 90, 420) * np.exp(-t(.05) / .012), 0.10, 0.8)
    if what == "mag_shut": add(y, m(0.06, 900, 5500, 10), 0.0, 0.6); add(y, scrape(0.09, 1200, 6500), 0.01, 0.35); add(y, m(0.10, 480, 4600, 14), 0.13, 1.0)
    if what == "bolt_open": add(y, m(0.06, 900, 5200, 9), 0.0, 0.8); add(y, scrape(0.16, 1100, 5600), 0.03, 0.42); add(y, m(0.08, 600, 3800, 11), 0.20, 0.8)
    if what == "bolt_round": add(y, m(0.05, 1500, 6500, 8), 0.0, 0.5); add(y, scrape(0.07, 1800, 6000), 0.02, 0.3); add(y, m(0.05, 900, 4200, 9), 0.09, 0.8)
    if what == "bolt_shut": add(y, scrape(0.13, 1000, 5400), 0.0, 0.42); add(y, m(0.08, 550, 4200, 12), 0.13, 1.0); add(y, m(0.05, 1200, 5200, 8), 0.21, 0.6)
    if what == "pump_open": add(y, m(0.07, 420, 3400, 12), 0.0, 0.9); add(y, scrape(0.10, 600, 3800), 0.02, 0.6); add(y, m(0.09, 340, 3000, 14), 0.11, 1.0)
    if what == "pump_shut": add(y, scrape(0.10, 600, 3800), 0.0, 0.6); add(y, m(0.11, 320, 3300, 15), 0.10, 1.1)
    if what == "pump_round": add(y, m(0.05, 700, 3400, 9), 0.0, 0.6); add(y, scrape(0.08, 900, 4200), 0.02, 0.4); add(y, m(0.05, 450, 2600, 9), 0.10, 0.9)
    if what == "drum_open": add(y, m(0.05, 1200, 5000, 8), 0.0, 0.8); [add(y, m(0.03, 1700, 6000, 6), 0.07 + 0.028 * k, 0.32) for k in range(5)]
    if what == "drum_round": add(y, m(0.05, 1300, 5600, 9), 0.0, 0.7); add(y, m(0.05, 800, 3600, 8), 0.06, 0.5)
    if what == "drum_shut": add(y, m(0.09, 520, 4000, 13), 0.0, 1.0); add(y, m(0.03, 1900, 6000, 6), 0.09, 0.4)
    if what == "dry": add(y, m(0.05, 1400, 6500, 9), 0.0, 1.0); add(y, m(0.03, 700, 2600, 7), 0.012, 0.5)
    x = np.arange(len(y)) / R
    return norm(y * np.minimum(1, (0.42 - x) / 0.05), 0.85)


def brass(paper):
    """An empty case on stone: three, four little touches, each its own."""
    y = np.zeros(int(0.5 * R)); at, k = 0.0, 1.0
    for i in range(3 if paper else 5):
        add(y, metal(0.05, 500, 2600, 10, 1.6) if paper else metal(0.07, 2300, 11000, 15, 0.55), at, k)
        at += 0.13 * 0.72 ** i * rng.uniform(0.8, 1.2); k *= 0.62
    return norm(y, 0.8)


def past():
    x = t(0.16); s = 0.00020
    y = 1.6 * np.where(x < 2 * s, 1 - x / s, 0) + band(noise(len(x)), 1500, 13000) * np.exp(-x / 0.0035) + 0.28 * band(noise(len(x)), 700, 3800) * np.exp(-x / 0.035)
    return norm(y)


def save(name, y, rate=R):
    if rate != R:
        y = band(y, 0, rate * 0.45, 6)[::R // rate]
    with wave.open(str(OUT / (name + ".wav")), "wb") as w:
        w.setparams((1, 2, rate, 0, "NONE", "")); w.writeframes((np.clip(y, -1, 1) * 32000).astype("<i2").tobytes())


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for g in GUNS:
        if g == "longeye": continue                      # the same barrel as the Ridge Rifle
        for i in range(3 if g in AUTO else 2): save(f"{g}_{i}", head(g, 0.30 if g in AUTO else 0.42))
    for name, g, a in (("pistol", "vesper", (1.3, 0.95, 0.42, [(0.21, 1.1, 1500)])), ("small", "bagula", (1.1, 0.8, 0.36, [(0.19, 0.9, 1700)])), ("rifle", "kestrel", (1.8, 1.35, 0.55, [(0.20, 1.5, 1500), (0.43, 1.0, 800)])),
                       ("heavy", "rifle", (2.2, 1.7, 0.62, [(0.22, 1.9, 1300), (0.46, 1.4, 700), (0.81, 0.8, 420)])), ("shot", "shotgun", (1.9, 1.5, 0.45, [(0.21, 1.6, 900), (0.44, 1.1, 520)]))):
        save("tail_" + name, tail(g, *a), 16000); save("far_" + name, far(g, a[0]), 16000)
    for h in "mag_open mag_round mag_shut bolt_open bolt_round bolt_shut pump_open pump_round pump_shut drum_open drum_round drum_shut dry".split(): save(h, hands(h))
    for i in range(3): save(f"brass_{i}", brass(False))
    save("paper_0", brass(True)); save("past", past())
