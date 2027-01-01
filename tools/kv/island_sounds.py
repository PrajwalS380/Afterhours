#!/usr/bin/env python3
"""The sounds of the island (AD-3), computed: no recording is used.   python3 tools/kv/island_sounds.py game/kv/sound/island
Feet on its eight grounds, palms, the sea, far shots between houses, rooms in the wind. Each is made of what really happens:
a step is a heel, a ball and a push, and every blade, grain or pebble that moves under them is one short burst of its own.
Loops are made as circles, so the end meets the beginning."""
import sys, wave, pathlib
import numpy as np

OUT = pathlib.Path(sys.argv[1])
R = 22050
rng = np.random.default_rng(1)


def band(n, lo, hi, tilt=0.0, r=R):
    """A circle of noise between two pitches, as loud as 1."""
    hz = np.fft.rfftfreq(n, 1 / r)
    s = np.fft.rfft(rng.standard_normal(n))
    g = 1 / (1 + (lo / np.maximum(hz, 1)) ** 4) / (1 + (hz / hi) ** 4) * np.maximum(hz, 40) ** tilt
    y = np.fft.irfft(s * g, n)
    return y / np.std(y)


def save(name, y, peak=0.70, r=R, round_=False):
    y = y / np.max(np.abs(y)) * peak
    if not round_:                                           # no click at either end
        a, b = int(0.0008 * r), int(0.030 * r)
        y[:a] *= np.linspace(0, 1, a)
        y[-b:] *= np.linspace(1, 0, b) ** 2
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(r)
        f.writeframes((y * 32767).astype("<i2").tobytes())


def grains(y, at, k, lo, hi, ms, r=R):
    """One short burst: a blade bends, a grain turns over."""
    n = int(r * ms / 1000 * 5)
    i = int(at * r)
    if i < 0 or i + n >= len(y):
        return
    f = np.exp(rng.uniform(np.log(lo), np.log(hi)))
    x = np.arange(n) / r
    b = band(max(n, 64), f / 1.7, f * 1.7, 0.0, r)[:n]
    y[i:i + n] += k * b * np.minimum(x / 0.0004, 1) * np.exp(-x / (ms / 1000))


# thud Hz, thud, its s | how many grains, their lowest and highest pitch, ms of one, loudness | swish: lo, hi, loudness | s the push lasts | squelch
GROUND = {
    "grass":   ((86, 0.55, 0.026), (46, 1400, 6500, 2.6, 0.30), (900, 5200, 0.34), 0.15, 0.0),      # wet, green, soft
    "straw":   ((96, 0.45, 0.022), (80, 2200, 9000, 1.6, 0.42), (1800, 7500, 0.26), 0.16, 0.0),     # dry: it breaks
    "red":     ((104, 0.80, 0.022), (60, 900, 5200, 2.2, 0.36), (500, 3600, 0.16), 0.11, 0.0),      # hard earth, small stones on it
    "sand":    ((72, 0.60, 0.034), (90, 1100, 6000, 1.3, 0.12), (500, 3800, 0.50), 0.17, 0.0),      # gives way, runs after
    "pebbles": ((118, 0.40, 0.018), (34, 900, 4600, 5.0, 0.95), (700, 4000, 0.10), 0.17, 0.0),      # each clicks at the next
    "rock":    ((122, 0.75, 0.015), (12, 1800, 7000, 1.4, 0.26), (1400, 6000, 0.20), 0.06, 0.0),    # a hard sole on hard stone
    "pans":    ((92, 0.55, 0.022), (70, 1500, 7800, 2.0, 0.52), (1200, 5000, 0.12), 0.10, 0.0),     # a dry crust cracks
    "marsh":   ((64, 0.70, 0.040), (16, 400, 2200, 4.5, 0.22), (200, 1500, 0.22), 0.16, 0.55),      # and lets go again
}
TAKES = 5


def step(kind):
    (hz, thud, s), (many, lo, hi, ms, loud), (slo, shi, swish), push, suck = GROUND[kind]
    n = int(R * 0.42)
    x = np.arange(n) / R
    y = np.zeros(n)
    gap = rng.uniform(0.060, 0.090)                          # heel → ball
    ball = rng.uniform(0.42, 0.66)
    f = hz * rng.uniform(0.92, 1.08)
    for at, k in ((0.002, 1.0), (gap, ball)):
        d = np.maximum(x - at, 0)
        on = (x >= at) * np.minimum(d / 0.0025, 1)
        y += thud * k * on * np.exp(-d / s) * (0.45 * np.sin(2 * np.pi * f * d * (1 + 0.5 * np.exp(-d * 60))) + 0.30 * band(n, hz * 0.6, hz * 3.0))
        y += 0.20 * k * on * np.exp(-d / 0.006) * band(n, 500, 3200)      # the sole
    # what lies there moves: most of it under heel and ball, the rest runs after
    for _ in range(int(many * rng.uniform(0.85, 1.15))):
        u = rng.uniform()
        at = 0.003 + rng.exponential(0.011) if u < 0.34 else gap + rng.exponential(0.018) if u < 0.72 else gap + rng.uniform(0.0, push)
        grains(y, at, loud * rng.uniform(0.15, 1.0) ** 1.6 * (1.0 if u < 0.72 else 0.5), lo, hi, ms * rng.uniform(0.6, 1.6))
    d = np.maximum(x - gap * 0.7, 0)
    y += swish * (x > gap * 0.7) * np.minimum(d / 0.030, 1) * np.exp(-np.maximum(d - 0.03, 0) / (push * 0.45)) * band(n, slo, shi) * (0.6 + 0.4 * np.abs(band(n, 12, 55)))
    d = np.maximum(x - 0.004, 0)
    y += 0.5 * swish * (x > 0.004) * np.minimum(d / 0.010, 1) * np.exp(-d / 0.030) * band(n, slo, shi)
    if suck:                                                  # wet earth holds the sole, then a few bubbles
        at = gap + rng.uniform(0.055, 0.085)
        d = np.maximum(x - at, 0)
        y += suck * 0.35 * (x > at) * np.minimum(d / 0.025, 1) * np.exp(-d / 0.035) * band(n, 260, 1700) * (0.35 + np.abs(band(n, 25, 90)))
        for _ in range(rng.integers(3, 6)):
            b = at + rng.uniform(0.0, 0.10); q = rng.uniform(320, 760); m = int(R * 0.016); i = int(b * R)
            z = np.arange(m) / R
            if i + m < n:
                y[i:i + m] += 0.22 * suck * np.sin(2 * np.pi * q * z * (1 + 14 * z)) * np.sin(np.pi * np.arange(m) / m) ** 2 * (1 + 0.6 * band(m, 300, 3000))
    y = np.tanh(1.1 * y)
    return y * np.minimum(1, (0.42 - x) / 0.10)


def palms(long_, r):
    """A head of palm leaves: stiff fingers that rattle on each other, never together, over a soft hiss. Even loudness: the gusts are made in the game."""
    n = int(r * long_)
    x = np.arange(n) / r
    y = 0.30 * band(n, 700, 5200, -0.3, r)
    for _ in range(9):                                        # nine leaves, each with its own slow swing
        turns = rng.integers(2, 2 + int(long_ * 0.55))        # whole swings round the circle
        a = np.clip(np.sin(2 * np.pi * (turns * x / long_ + rng.uniform())) + 0.55 * np.sin(2 * np.pi * (rng.integers(1, 9) * x / long_ + rng.uniform())), 0, None) ** 1.5
        rattle = np.abs(band(n, 9, rng.uniform(26, 48), 0.0, r)) ** 1.8
        y += 0.22 * a * rattle * band(n, rng.uniform(1100, 2200), rng.uniform(4800, 9000), 0.0, r)
    for _ in range(int(long_ * 26)):                          # single fingers tick
        m = int(r * 0.012); i = rng.integers(0, n); z = np.arange(m) / r
        y[np.arange(i, i + m) % n] += rng.uniform(0.2, 1.0) ** 2 * 1.5 * band(m, 1200, 6000, 0.0, r) * np.exp(-z / 0.0022)
    return np.tanh(0.42 * y)


def scrape(r):
    """A dry leaf drags over the trunk."""
    n = int(r * rng.uniform(0.7, 1.05)); x = np.arange(n) / r; e = np.sin(np.pi * x / x[-1]) ** 1.4
    return e * band(n, 900, 5200, 0.0, r) * (0.15 + np.abs(band(n, 18, 70, 0.0, r)) ** 1.7)


def sea_bed(long_, r):
    """The sea without any single wave: far, low, wide."""
    n = int(r * long_)
    y = 0.9 * band(n, 50, 380, -0.5, r) + 0.22 * band(n, 350, 2200, -0.4, r)
    x = np.arange(n) / r
    w = sum(np.sin(2 * np.pi * (k * x / long_ + rng.uniform())) / 3 for k in (1, 2, 3))
    return y * (1 + 0.14 * w)


def wave_(r):
    """One wave: it stands up, breaks along its length, runs up, and drains through the stones."""
    long_ = rng.uniform(4.6, 5.4); n = int(r * long_); x = np.arange(n) / r
    up, brk = rng.uniform(0.7, 1.1), rng.uniform(0.25, 0.5)
    def swell(at, a, b):
        d = x - at
        return np.where(d < 0, 0, np.where(d < a, np.sin(np.clip(d / a, 0, 1) * np.pi / 2) ** 2, np.exp(-(d - a) / b)))
    y = 0.60 * swell(0.0, up, 0.9) * band(n, 45, 240, -0.4, r)
    for k in range(4):                                        # not all of it falls at once
        y += 0.24 * swell(up * 0.55 + k * rng.uniform(0.10, 0.22), brk, rng.uniform(0.6, 1.0)) * band(n, 260 + 90 * k, 2300 + 500 * k, -0.5, r)
    y += 0.28 * swell(up + 0.25, 0.7, 1.1) * band(n, 1300, 6500, -0.3, r) * (0.7 + 0.3 * np.abs(band(n, 6, 30, 0.0, r)))
    y += 0.11 * swell(up + 1.5, 0.9, 0.7) * band(n, 1700, 5200, 0.0, r) * np.abs(band(n, 9, 36, 0.0, r)) ** 1.6
    return np.tanh(0.55 * y) * np.minimum(1, (long_ - x) / 0.9) ** 2


def answer(kind, r):
    """What a row of houses gives back of a far shot: no crack left, a soft blow from each front, then the street."""
    far = {"near": (1900, 0.75), "far": (1100, 1.15), "deep": (620, 1.5)}[kind]
    n = int(r * far[1]); x = np.arange(n) / r
    y = np.zeros(n)
    at = 0.0
    for k in range(7):
        d = np.maximum(x - at, 0)
        y += 0.80 ** k * (x >= at) * np.minimum(d / (0.003 + 0.002 * k), 1) * np.exp(-d / (0.028 + 0.012 * k)) * band(n, 70, far[0] * 0.90 ** k, -0.2, r)
        at += rng.uniform(0.024, 0.075)
    y += 0.34 * np.minimum(x / 0.06, 1) * np.exp(-x / (far[1] * 0.20)) * band(n, 80, far[0] * 0.7, -0.3, r)
    return y * np.minimum(1, (far[1] - x) / (0.3 * far[1])) ** 2


def creak(r):
    """A beam gives in the wind: it sticks and slips, faster, then slower. Wood, so dull, and never on one note."""
    long_ = rng.uniform(0.5, 1.0); n = int(r * long_); x = np.arange(n) / r
    u = x / long_
    speed = rng.uniform(26, 44) * (0.5 + 1.2 * np.sin(np.pi * u) ** 1.2) * (1 + 0.16 * band(n, 3, 14, 0.0, r))
    turn = np.cumsum(speed) / r
    slips = np.flatnonzero(np.diff(np.floor(turn)) > 0)
    y = np.zeros(n + int(0.05 * r))
    for i in slips:
        m = int(0.022 * r); z = np.arange(m) / r; k = rng.uniform(0.5, 1.0) * np.sin(np.pi * min(i / n, 1)) ** 0.8
        y[i:i + m] += k * (band(m, 240, 900, 0.0, r) * np.exp(-z / 0.0050) + 0.45 * band(m, 900, 2600, 0.0, r) * np.exp(-z / 0.0022))
    return y[:n]


def drip(r):
    """A drop from a leak onto boards or stone."""
    n = int(r * 0.16); x = np.arange(n) / r
    y = band(n, 1100, 5200, 0.0, r) * np.exp(-x / 0.0028) + 0.5 * band(n, 260, 800, 0.0, r) * np.exp(-x / 0.010)
    at = rng.uniform(0.010, 0.022); d = np.maximum(x - at, 0)      # the small splash after it
    return y + 0.35 * (x > at) * np.exp(-d / 0.016) * band(n, 1800, 7000, 0.0, r)


OUT.mkdir(parents=True, exist_ok=True)
for kind in GROUND:
    for i in range(TAKES):
        y = step(kind)                                       # all as loud to the ear; the game's own table says which ground is louder
        y *= 0.066 / np.sqrt(np.mean(y[:5000] ** 2))
        save("%s_%d" % (kind, i), y, min(0.70, np.max(np.abs(y))))
save("palms_0", palms(7.3, 20000), 0.62, 20000, True)
save("palms_1", palms(10.7, 20000), 0.62, 20000, True)
for i in range(3):
    save("leaf_%d" % i, scrape(20000), 0.6, 20000)
save("sea_bed", sea_bed(8.3, 11025), 0.60, 11025, True)
for i in range(4):
    save("wave_%d" % i, wave_(15600), 0.70, 15600)
for k in ("near", "far", "deep"):
    for i in range(2):
        save("answer_%s_%d" % (k, i), answer(k, 11025), 0.70, 11025)
for i in range(4):
    save("creak_%d" % i, creak(16000), 0.6, 16000)
    save("drip_%d" % i, drip(16000), 0.6, 16000)
print("%d files, %.2f MB" % (len(list(OUT.glob("*.wav"))), sum(p.stat().st_size for p in OUT.glob("*.wav")) / 1e6))
