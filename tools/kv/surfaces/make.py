#!/usr/bin/env python3
"""K-05: draws our own surfaces by rule, in real sizes (chapter 48). No photo and nothing from anyone else.

    python3 tools/kv/surfaces/make.py [name ...]      writes game/kv/world/surfaces/pictures/
    python3 tools/kv/surfaces/make.py --look <dir>    also a png of each, lit from the side, to look at

Each surface is a square that repeats: <name>_colour.webp (what it reflects, dry) and <name>_form.webp (red and green: slope,
blue: height). Rows ("bands") may be shifted by the shader, so a wall never shows the same square twice. The grain that is
finer than 4 mm lives in a few small pictures shared by family: grain_<family>.webp.
Same code, same pictures: every accident comes from a number.
"""
import io
import pathlib
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[3]
OUT = ROOT / "game/kv/world/surfaces/pictures"
N, SMALL = 1024, 512
MOST = 190 * 1024                      # a file never gets larger: the quality goes down first


# --- tools: everything repeats at the edges -------------------------------------------------------------------------------

def waves(n):
    f = np.fft.fftfreq(n) * n
    k = np.hypot(f[:, None], f[None])
    k[0, 0] = 1
    return k, f


def cloud(seed, slope=1.8, low=1, high=400, n=N, stretch=(1, 1)):
    """Noise with more of the large than of the small. low, high: how many waves fit across. Mean 0, spread 1."""
    k, f = waves(n)
    k = np.hypot(f[:, None] * stretch[0], f[None] * stretch[1])
    k[0, 0] = 1
    a = np.where((k >= low) & (k <= high), k ** -slope, 0)
    s = np.fft.ifft2(np.fft.fft2(np.random.default_rng(seed).normal(size=(n, n))) * a).real
    return (s - s.mean()) / s.std()


def soft(a, px):
    k, f = waves(a.shape[0])
    k[0, 0] = 0
    return np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi * k * px / a.shape[0]) ** 2)).real


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bend(a, dx, dy):
    """Pushes a picture around by dx, dy pixels (nearest, wraps)."""
    n = a.shape[0]
    y, x = np.mgrid[:n, :n]
    return a[(y + dy).round().astype(int) % n, (x + dx).round().astype(int) % n]


def cells(seed, across, n=N):
    """Distance to the nearest point, to the second nearest (in cells), and that point's number."""
    r = np.random.default_rng(seed)
    p = r.random((across, across, 2))
    num = r.permutation(across * across).reshape(across, across)
    y, x = np.mgrid[:n, :n] * across / n
    cy, cx = y.astype(int), x.astype(int)
    d1 = np.full((n, n), 9.0); d2 = d1.copy(); who = np.zeros((n, n), int)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            iy, ix = (cy + oy) % across, (cx + ox) % across
            d = np.hypot(cy + oy + p[iy, ix, 0] - y, cx + ox + p[iy, ix, 1] - x)
            near = d < d1
            d2 = np.where(near, d1, np.minimum(d2, d)); who = np.where(near, num[iy, ix], who); d1 = np.where(near, d, d1)
    return d1, d2, who


def stones(seed, rows, widths, gap, wobble, n=N, round_=2.0):
    """Rows of stones or bricks. widths(row, r): list that sums to 1. gap in pixels.
    Gives: distance to the edge in pixels, number of the stone, place inside it (0–1, 0–1)."""
    r = np.random.default_rng(seed)
    y, x = np.mgrid[:n, :n].astype(float)
    wx, wy = cloud(seed + 1, 1.2, 8, 120, n) * wobble, cloud(seed + 2, 1.2, 8, 120, n) * wobble
    hi = n / rows
    row = np.floor(y / hi).astype(int) % rows         # the row itself stays straight: the shader shifts whole rows
    fy = y - np.floor(y / hi) * hi
    edge = np.zeros((n, n)); num = np.zeros((n, n), int); u = np.zeros((n, n)); count = 0
    for i in range(rows):
        w = np.array(widths(i, r)); ends = np.concatenate([[0], np.cumsum(w / w.sum())]) * n
        m = row == i
        px = (x[m] + wx[m] + r.random() * n) % n
        k = np.clip(np.searchsorted(ends, px, "right") - 1, 0, len(w) - 1)
        a, b = ends[k], ends[k + 1]
        dx = np.minimum(px - a, b - px) - gap / 2
        dy = np.minimum(fy[m], hi - fy[m]) - gap / 2 + wy[m] * step(0, 6, np.minimum(fy[m], hi - fy[m]))
        q = np.hypot(np.maximum(round_ * 3 - dx, 0), np.maximum(round_ * 3 - dy, 0))
        edge[m] = np.where((dx < round_ * 3) & (dy < round_ * 3), round_ * 3 - q, np.minimum(dx, dy))
        num[m] = count + k; u[m] = (px - a) / (b - a); count += len(w)
    return edge, num, u, fy / hi


def per(num, seed, a=-1.0, b=1.0):
    """One number for each stone."""
    return np.random.default_rng(seed).uniform(a, b, num.max() + 1)[num]


def rgb(*c):
    """Colours as eyes see them (sRGB 0–255) to amounts of light."""
    c = np.array(c, float) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def flat(c, n=N):
    return np.ones((n, n, 1)) * np.asarray(c)


def mix(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[..., None]


def cracks(seed, across, wide, broken=0.0):
    d1, d2, _ = cells(seed, across)
    c = 1 - step(0, wide, bend(d2 - d1, cloud(seed + 5, 1.4, 4, 90) * 9, cloud(seed + 6, 1.4, 4, 90) * 9))
    return c * step(broken - .4, broken + .4, cloud(seed + 7, 2, 1, 12))


# --- the nine ------------------------------------------------------------------------------------------------------------
# Each gives: colour (light 0–1), height in mm, metres across.

def slab():
    """Old Port slab: basalt and grey sandstone, rows of 50 cm, worn hollow by feet, black joints, salt."""
    m = 4.0; px = N / m / 1000                        # pixels in a mm
    e, num, u, v = stones(11, 8, lambda i, r: r.uniform(.5, 1.05, 5 + i % 2), 9 * px, .55, round_=1.8)
    inside = step(-1.0, 1.6, e)
    worn = (1 - (2 * u - 1) ** 2) * (1 - (2 * v - 1) ** 2)
    chisel = np.sin((np.mgrid[:N, :N][1] * per(num, 3, .5, 1) + np.mgrid[:N, :N][0] * per(num, 4, -1, 1)) * .55 + cloud(5, 1.5, 2, 60) * 1.6)
    left = step(.1, .9, 1 - worn + cloud(6, 1.6, 2, 40) * .25)       # tool marks stay where nobody walks
    chip = step(.9, 1.5, cloud(7, 1.1, 10, 160)) * (1 - step(2, 15, e))
    pits = step(1.7, 2.4, cloud(8, .5, 60, 300))
    h = inside * (7 + per(num, 9, -2.5, 2.5) + (u - .5) * per(num, 10, -3, 3) + (v - .5) * per(num, 12, -3, 3)) - worn * 3 * inside
    h += cloud(13, 1.9, 2, 200) * .7 * inside + chisel * .35 * left * inside - chip * 5 - pits * 1.1 * inside + cloud(14, .9, 30, 300) * .5 * (1 - inside)
    c = mix(flat(rgb(96, 94, 90)), flat(rgb(122, 113, 99)), step(-.2, .8, per(num, 15)))
    c = mix(c, flat(rgb(74, 76, 78)), step(.3, .9, per(num, 16)))
    c *= (1 + per(num, 17, -.16, .16) + cloud(18, 1.3, 3, 200) * .1 + left * chisel * .05 - pits * .3)[..., None]
    c = mix(c, flat(rgb(150, 146, 136)), step(1.2, 2.6, cloud(19, 1.5, 3, 60)) * .35 * (1 - worn))   # salt
    c = mix(c, c * .62, step(.6, 1.9, cloud(20, 1.7, 2, 50)) * .8)                                    # old oil and tea
    c = mix(flat(rgb(38, 35, 30)) * (1 + cloud(21, .8, 20, 300) * .18)[..., None], c, inside)
    return c, h, m


def kerb():
    """Basalt kerb: blocks 90 cm long and 20 cm high, fine and dark, wheels have rubbed it, rests of yellow and black paint."""
    m = 4.0
    e, num, u, v = stones(31, 20, lambda i, r: r.uniform(.8, 1.1, 4), 2.0, .5, round_=1.4)
    inside = step(-.7, 1.3, e)
    y, x = np.mgrid[:N, :N]
    point = step(1.0, 1.9, cloud(32, .3, 60, 240))                    # marks of the point chisel
    rub = step(.4, 1.6, cloud(33, 1.4, 2, 300, stretch=(.18, 5)))      # long scratches from wheels
    h = inside * (5 + per(num, 34, -.8, .8)) + cloud(35, 1.8, 3, 200) * .6 * inside - point * 1.3 * inside * (1 - rub * .7) - step(1, 1.8, cloud(36, 1.1, 12, 160)) * (1 - step(1, 9, e)) * 5
    c = flat(rgb(66, 67, 70)) * (1 + per(num, 37, -.14, .14) + cloud(38, 1.1, 4, 300) * .09 - point * .18)[..., None]
    c = mix(c, flat(rgb(118, 116, 111)), rub * .3)
    paint = np.where(num % 2 == 0, 1.0, 0.0)
    stays = step(.05, .4, cloud(39, 1.2, 4, 260) + .1 - rub * .9 - point * .5) * inside
    c = mix(c, np.where(paint[..., None] > 0, rgb(178, 146, 60), rgb(33, 33, 34)) * (1 + cloud(40, 1.4, 2, 120) * .1)[..., None], stays * .82)
    c = mix(flat(rgb(35, 32, 28)), c, inside)
    return c, h + stays * .3, m


def grindstone():
    """Grindstone step: one long sandstone for each 33 cm, layers in it, hollow and shiny where the feet go."""
    m = 4.0
    e, num, u, v = stones(51, 12, lambda i, r: r.uniform(.9, 1.1, 2), 2.0, .35, round_=2.2)
    inside = step(-.7, 1.3, e)
    layers = cloud(52, 1.0, 3, 300, stretch=(1, 14))
    feet = np.exp(-((u - per(num, 53, .32, .42)) / .2) ** 2) * step(0, .6, v)
    h = inside * 6 - feet * 9 + layers * .35 * (1 - feet * .8) + cloud(54, 1.8, 3, 200) * .5 - step(1.1, 1.9, cloud(55, 1.1, 10, 150)) * (1 - step(1, 12, e)) * 6
    c = mix(flat(rgb(139, 126, 104)), flat(rgb(119, 111, 99)), step(-.5, .5, per(num, 56)))
    c = c * (1 + layers * .07 + cloud(57, 1.2, 4, 300) * .06)[..., None]
    c = mix(c, flat(rgb(156, 111, 74)), step(.6, 2.2, cloud(58, 1.6, 2, 60, stretch=(1, 5))) * .5)      # iron in the stone
    c = mix(c, c * rgb(205, 200, 194), feet)                          # skin fat and dirt
    c = mix(c, flat(rgb(52, 47, 40)), (1 - step(1, 26, e)) * .45 * step(-.6, .8, cloud(59, 1.4, 4, 120)))
    return mix(flat(rgb(38, 34, 29)), c, inside), h, m


def brick():
    """Hand-made red: 23 × 7.5 cm, 1 cm of lime mortar, a course is 8.5 cm. Long and short bricks in turn. Salt."""
    m = 4.08
    def bond(i, r):
        return ([23.0, 1 * 11.0] * 12)[:24]                           # Flemish: a long one, a short one
    e, num, u, v = stones(71, 48, bond, 2.6, .8, round_=1.2)
    r1 = cloud(72, 1.0, 14, 260)
    inside = step(-.6 , 1.3, e + r1 * .55)
    dig = per(num, 73, -2.2, 2.0)
    hole = step(1.5, 2.3, cloud(74, .7, 40, 260))
    lost = step(.86, .9, per(num, 75, 0, 1)) * step(-.6, .5, cloud(76, 1.4, 6, 140))      # the face of some has come off
    h = inside * (7.5 + dig + (u - .5) * per(num, 77, -1.6, 1.6) + (v - .5) * per(num, 78, -1.6, 1.6)) + cloud(79, 1.5, 10, 300) * .55 - hole * 1.6 * inside - lost * inside * 6
    h += (1 - inside) * (1.5 + cloud(80, 1.0, 20, 300) * .8 - step(.8, 1.8, cloud(81, 1.6, 3, 80)) * 4)
    t = per(num, 82, 0, 1)
    c = mix(flat(rgb(126, 74, 58)), flat(rgb(146, 94, 72)), t)
    c = mix(c, flat(rgb(108, 58, 50)), step(.72, .95, per(num, 83, 0, 1)))                # near the fire: dark
    c = mix(c, flat(rgb(164, 122, 98)), step(.8, 1, per(num, 84, 0, 1)) * .8)              # far from it: pale
    c *= (1 + per(num, 85, -.1, .1) + cloud(86, 1.0, 8, 300) * .1 - hole * .3)[..., None]
    c = mix(c, flat(rgb(150, 88, 66)) * (1 + r1 * .12)[..., None], lost)
    mortar = flat(rgb(150, 140, 122)) * (1 + cloud(87, .8, 12, 300) * .13)[..., None]
    c = mix(mortar, c, inside)
    c = mix(c, flat(rgb(196, 188, 176)), step(1.0, 2.6, cloud(88, 1.5, 2, 200)) * .5)      # salt blooms
    c = mix(c, c * .55, step(.5, 2.2, cloud(89, 1.7, 1, 40)) * .7)                          # soot
    return c, h, m


def lime_wash():
    """Lime wash white: many coats with a wide brush, chalky, hair cracks, grey where hands and smoke came, bare in spots."""
    m = 4.0
    brush = cloud(101, .8, 6, 400, stretch=(2.4, .35)) * step(-.4, .4, cloud(102, 2, 2, 8)) + cloud(103, .8, 6, 400, stretch=(.35, 2.4)) * step(-.4, .4, -cloud(102, 2, 2, 8))
    wall = cloud(104, 2.1, 1, 60)                                    # the trowel left it uneven
    hair = cracks(105, 13, .035, .5)
    fall = cloud(106, 1.35, 3, 220) + cloud(107, 2, 1, 6) * .6
    off = step(1.72, 1.8, fall)                                      # the coats have come off
    rim = step(1.5, 1.72, fall) * (1 - off)
    h = wall * 2.2 + brush * .16 * (1 - off) - hair * 1.0 - off * 2.0 + rim * .5 + off * cloud(108, 1.1, 20, 300) * .4
    c = flat(rgb(196, 191, 178)) * (1 + brush * .035 + cloud(109, 1.6, 2, 200) * .045)[..., None]
    c = mix(c, flat(rgb(206, 194, 164)), step(-.3, 1.8, cloud(110, 2, 1, 14)) * .55)         # yellowed
    c = mix(c, flat(rgb(118, 112, 102)), step(.3, 2.4, cloud(111, 1.5, 2, 120)) * .5)         # smoke, hands
    c = mix(c, flat(rgb(94, 88, 78)), hair * .75)
    under = mix(flat(rgb(158, 143, 118)), flat(rgb(136, 122, 102)), step(-1, 1, cloud(112, 1.2, 6, 240)))
    c = mix(c, under, off)
    c = mix(c, c * .75, (step(1.35, 1.8, fall) - off) * .35 * step(0, 1, cloud(113, 1, 10, 200)))
    return c, h, m


def blue_over_green():
    """Blue over green: plaster, white of 1931, green of 1968, two blues. It comes off in flakes, always in that order."""
    m = 4.0
    flake = sum(per(cells(140 + i, a)[2], 145 + i) * w for i, (a, w) in enumerate(((46, .42), (100, .26))))   # it breaks along hair cracks: corners, not clouds
    base = cloud(121, 1.7, 2, 90) + cloud(122, 2.2, 1, 8) * .6 + bend(flake, cloud(142, 1.3, 6, 120) * 3, cloud(143, 1.3, 6, 120) * 3)
    fine = cloud(123, .9, 20, 380) * .17
    lay = [step(a, a + .035, base + fine + cloud(124 + i, 1.7, 2, 60) * .22) for i, a in enumerate((.88, 1.28, 1.62, 2.0))]   # off: blue 2, blue 1, green, white
    edge = [step(a - .2, a, base + fine + cloud(124 + i, 1.7, 2, 60) * .22) - lay[i] for i, a in enumerate((.88, 1.28, 1.62, 2.0))]
    roll = cloud(130, .6, 60, 400)
    y = np.mgrid[:N, :N][0]
    runs = cloud(131, 1.0, 5, 200, stretch=(4, .2))                  # rain runs down
    craq = cracks(132, 30, .06, .25)
    h = cloud(133, 2.1, 1, 60) * 1.8 + roll * .09
    for l, ed, t in zip(lay, edge, (.7, .7, .6, .9)):
        h += -l * t + ed * .55                                       # edges stand up a little
    h -= craq * .7 * (1 - lay[0])
    c = flat(rgb(58, 112, 142)) * (1 + roll * .02 + cloud(134, 1.7, 1, 120) * .06)[..., None]
    c = mix(c, flat(rgb(104, 148, 164)), step(-.2, 2.0, cloud(135, 1.8, 1, 30) + runs * .4) * .55)      # bleached by the sun
    c = mix(c, flat(rgb(38, 66, 80)), step(.5, 2.4, runs + cloud(136, 1.8, 1, 12) * .5) * .5)
    c = mix(c, c * .5, craq * .8)
    c = mix(c, flat(rgb(72, 130, 146)) * (1 + roll * .03)[..., None], lay[0])
    c = mix(c, flat(rgb(96, 128, 92)) * (1 + cloud(137, 1.4, 3, 160) * .08)[..., None], lay[1])
    c = mix(c, flat(rgb(188, 183, 168)) * (1 + cloud(138, 1.2, 3, 200) * .06)[..., None], lay[2])
    c = mix(c, flat(rgb(146, 130, 106)) * (1 + cloud(139, 1.0, 8, 300) * .12)[..., None], lay[3])
    for ed in edge[:3]:
        c = mix(c, c * .72, np.clip(ed, 0, 1) * .5)
    return c, h, m


def boards():
    """Worn floor board: 24 cm wide, laid along x, gaps full of dust, nails each 60 cm, bright where people walk."""
    m = 3.84
    e, num, u, v = stones(151, 16, lambda i, r: r.uniform(.8, 1.2, 2), 1.7, .12, round_=1.0)
    inside = step(-.5, 1.0, e)
    y, x = np.mgrid[:N, :N].astype(float)
    s = per(num, 152, 0, 1000)
    heart = per(num, 153, -.6, 1.6)                                  # where the middle of the tree was
    q = (v - heart) * 9 + cloud(154, 2.0, 1, 40, stretch=(3, .35)) * .55 + s
    knot = np.zeros((N, N)); r = np.random.default_rng(155)
    for _ in range(15):
        ky, kx, kr = r.integers(16) * 64 + r.uniform(18, 46), r.random() * N, r.uniform(4, 9)
        dx = (x - kx + N / 2) % N - N / 2; d = np.hypot(dx / 1.7, y - ky)
        on = (np.floor(y / 64) == ky // 64)
        q += np.exp(-(d / (kr * 2.4)) ** 2) * 2.6 * on; knot = np.maximum(knot, (1 - step(kr * .55, kr, d)) * on)
    ring = .5 + .5 * np.sin(q * 2 * np.pi); ring = ring ** 2.2
    fibre = cloud(156, .7, 6, 440, stretch=(4, .09))
    walk = step(-.7, 1.2, cloud(157, 2, 1, 6, stretch=(1.4, .7)))
    h = inside * (4 + per(num, 158, -.8, .8) + (v - .5) * per(num, 159, -1.6, 1.6) - ((2 * v - 1) ** 2) * -.7) - ring * .55 * (.4 + walk * .6) + fibre * .16 + knot * .7
    nail = np.zeros((N, N)); halo = nail.copy()
    for kx in np.arange(0, N, N * .6 / m):
        for ky in range(16):
            for off in (14, 50):
                d = np.hypot((x - kx - r.uniform(-3, 3) + N / 2) % N - N / 2, y - (ky * 64 + off + r.uniform(-2, 2)))
                nail = np.maximum(nail, 1 - step(1.0, 1.8, d)); halo = np.maximum(halo, np.exp(-(d / 5) ** 2))
    h -= nail * .9
    split = step(2.2, 2.7, cloud(160, .9, 2, 300, stretch=(4, .06)))
    h -= split * 2.5 * inside
    c = mix(flat(rgb(122, 98, 74)), flat(rgb(94, 72, 54)), per(num, 161, 0, 1))
    c = mix(c, c * rgb(172, 156, 138), ring * .75)
    c *= (1 + fibre * .09 + cloud(162, 1.6, 2, 60) * .07)[..., None]
    c = mix(c, flat(rgb(150, 122, 92)), walk * .28)                   # dry and pale where feet took the oil
    c = mix(c, flat(rgb(52, 33, 22)), knot * .8)
    c = mix(c, flat(rgb(40, 28, 22)), np.clip(halo * .55 + split * .8, 0, 1))
    c = mix(c, flat(rgb(74, 66, 60)), nail)
    c = mix(c, c * .6, step(.9, 2.2, cloud(163, 1.6, 2, 50)) * .7)     # something was spilt
    return mix(flat(rgb(34, 28, 22)), c, inside), h, m


def _sheets(seed):
    """Sheets of 76 cm with ten waves of 76 mm, 18 mm deep. The waves run along x; the shader turns it."""
    m = 3.8
    y, x = np.mgrid[:N, :N].astype(float)
    r = np.random.default_rng(seed)
    band = np.floor(y / N * 5).astype(int) % 5
    v = y / N * 5 % 1
    wave = np.cos(v * 10 * 2 * np.pi)
    join = r.random(5)[band] * N                                       # one sheet ends, the next lies over it
    d = (x - join) % N
    dent = cloud(seed + 1, 2.4, 2, 22)
    h = wave * 9 * (1 - step(1.1, 2.6, np.abs(dent)) * .35) + dent * 1.4
    h += np.where(d < N / 2, 1.2, 0) * (1 - step(0, N * .4, d))
    h += np.where(v > .955, 1.3, 0) + np.where(v < .012, -1.2, 0)       # the side lap
    lap = np.exp(-(d / 5) ** 2) + np.exp(-((N - d) / 2.5) ** 2) * .6
    bolt = np.zeros((N, N)); under = bolt.copy()
    for b in range(5):
        for kx in (r.random() * 40 + np.arange(4) * N / 4):
            for w in (1, 4, 7):
                ky = (b + w / 10) * N / 5
                dx = (x - kx + N / 2) % N - N / 2; dy = (y - ky + N / 2) % N - N / 2; q = np.hypot(dx, dy)
                bolt = np.maximum(bolt, 1 - step(2.0, 3.6, q))
                run = np.where((dx > 0) & (np.abs(dy) < 5 + dx * .02), np.exp(-dx / r.uniform(40, 170)) * np.exp(-(dy / 4.5) ** 2), 0)
                under = np.maximum(under, run * r.uniform(.3, 1))
    h += bolt * 3.5
    return m, wave, v, lap, bolt, under, h, dent


def tin():
    """Wavy tin sheet: zinc with its flowers, white bloom, first rust below the bolts and at the laps."""
    m, wave, v, lap, bolt, under, h, dent = _sheets(171)
    _, _, who = cells(172, 120)
    flowers = per(who, 173, -1, 1)
    c = flat(rgb(146, 151, 154)) * (1 + flowers * .07 + cloud(174, 1.5, 2, 200, stretch=(3, .5)) * .07)[..., None]
    c = mix(c, flat(rgb(182, 184, 180)), step(.7, 2.0, cloud(175, 1.3, 3, 160)) * .5)        # white bloom
    c = mix(c, flat(rgb(92, 90, 86)), step(.2, 1, -wave) * .45 * step(-.7, .8, cloud(176, 1.4, 3, 200, stretch=(2, .5))))  # dirt lies in the valleys
    rust = np.clip(under * 1.1 + lap * .6 * step(-.3, .8, cloud(177, 1.2, 6, 240)) + step(1.75, 2.5, cloud(178, 1.4, 3, 260)), 0, 1)
    c = mix(c, flat(rgb(122, 74, 44)) * (1 + cloud(179, 1, 10, 300) * .2)[..., None], rust * .85)
    c = mix(c, flat(rgb(80, 74, 70)), bolt * .8)
    return c, h + rust * cloud(180, .8, 40, 300) * .15, m


def rusted_tin():
    """Rusted tin: the same sheet twenty monsoons later. Orange, brown and black, zinc only in islands, some holes begin."""
    m, wave, v, lap, bolt, under, h, dent = _sheets(191)
    a = cloud(192, 1.35, 2, 300) + cloud(193, 1.6, 2, 60, stretch=(3, .4)) * .5 + under * 1.2 + lap * .5 - wave * .3
    zinc = 1 - step(-1.35, -1.0, a)
    c = mix(flat(rgb(94, 64, 48)), flat(rgb(126, 82, 54)), step(-.6, .9, cloud(194, 1.1, 4, 300)))
    c = mix(c, flat(rgb(66, 43, 34)), step(.5, 1.7, a) * .85)
    c = mix(c, flat(rgb(152, 100, 62)), step(1.0, 2.2, cloud(195, 1.0, 8, 300)) * .55)       # fresh rust
    c = mix(c, flat(rgb(140, 138, 132)) * (1 + cloud(196, 1.2, 6, 200) * .08)[..., None], zinc * .9)
    flake = step(.7, 1.1, cloud(197, 1.0, 14, 300))
    c *= (1 + cloud(198, .8, 20, 400) * .11 - flake * .16)[..., None]
    c = mix(c, flat(rgb(50, 34, 28)), bolt * .7)
    return c, h - (1 - zinc) * .4 + flake * .55 + (1 - zinc) * cloud(199, .8, 30, 400) * .3, m


SURFACES = {"slab": slab, "kerb": kerb, "grindstone": grindstone, "brick": brick, "lime_wash": lime_wash, "blue_over_green": blue_over_green,
            "boards": boards, "tin": tin, "rusted_tin": rusted_tin}


# --- grain: 40 cm across, shared by family. Height in mm and a tone ------------------------------------------------------

def grain_stone():
    n = SMALL
    d1, d2, who = cells(301, 90, n)
    pit = step(1.5, 2.3, cloud(302, .5, 30, 200, n))
    h = cloud(303, 1.1, 8, 240, n) * .11 - pit * .5 + (per(who, 304) * .05)
    return h, per(who, 305) * .3 + cloud(306, .7, 20, 250, n) * .3 - pit * .9


def grain_plaster():
    n = SMALL
    hair = cloud(311, .9, 6, 250, n, stretch=(2.6, .5))
    sand = step(1.5, 2.4, cloud(312, .3, 60, 220, n))
    return hair * .07 + sand * .2 + cloud(313, 1.4, 4, 200, n) * .1, hair * .28 + cloud(314, .8, 10, 250, n) * .3 + sand * .4


def grain_wood():
    n = SMALL
    f = cloud(321, .8, 4, 250, n, stretch=(5, .1))
    pore = step(1.3, 2.2, cloud(322, .4, 10, 250, n, stretch=(5, .16)))
    return f * .07 - pore * .22 + cloud(323, 1.6, 4, 60, n) * .03, f * .4 - pore * .8


def grain_metal():
    n = SMALL
    scratch = step(2.0, 2.9, cloud(331, .3, 2, 250, n, stretch=(9, .1))) + step(2.2, 3.0, cloud(332, .3, 2, 250, n, stretch=(.1, 9)))
    return cloud(333, 1.4, 6, 220, n) * .025 - scratch * .05, cloud(334, 1.2, 4, 240, n) * .4 + scratch * .9


def grain_rust():
    n = SMALL
    d1, d2, who = cells(341, 60, n)
    a = cloud(342, .8, 12, 250, n)
    lift = step(.3, .9, cloud(343, 1.2, 6, 200, n))
    return a * .16 + lift * .3 + per(who, 344) * .04, a * .45 + lift * .5


GRAINS = {"stone": grain_stone, "plaster": grain_plaster, "wood": grain_wood, "metal": grain_metal, "rust": grain_rust}


# --- out -----------------------------------------------------------------------------------------------------------------

def normals(h, mm_per_px):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * mm_per_px)
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * mm_per_px)
    n = np.dstack([-dx, dy, np.ones_like(h)])                          # green points up
    return n / np.linalg.norm(n, axis=2, keepdims=True)


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def save(path, a, start):
    im = Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype("u1"))
    for q in range(start, 20, -4):
        b = io.BytesIO(); im.save(b, "WEBP", quality=q, method=6)
        if b.tell() <= MOST:
            break
    path.write_bytes(b.getvalue())
    return "%s %d KB q%d" % (path.name, b.tell() // 1024, q)


def form(h, mm_per_px):
    n = normals(h, mm_per_px)
    lo, hi = np.percentile(h, [.5, 99.5])
    return np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, np.clip((h - lo) / (hi - lo), 0, 1)])


def look(c, h, mm_per_px):
    n = normals(h, mm_per_px); l = np.array([-.55, .45, .7]); l /= np.linalg.norm(l)
    return Image.fromarray((srgb(c * (np.clip(n @ l, 0, 1) * 2.2 + .15)[..., None]) * 255).astype("u1"))


def main():
    args = sys.argv[1:]
    where = None
    if "--look" in args:
        i = args.index("--look"); where = pathlib.Path(args[i + 1]); where.mkdir(parents=True, exist_ok=True); del args[i:i + 2]
    OUT.mkdir(parents=True, exist_ok=True)
    for name, f in SURFACES.items():
        if args and name not in args:
            continue
        c, h, m = f()
        print(name, m, "m,", save(OUT / f"{name}_colour.webp", srgb(c), 88), "·", save(OUT / f"{name}_form.webp", form(h, m * 1000 / N), 92), "· light %.3f" % c.mean())
        if where:
            look(c, h, m * 1000 / N).save(where / f"{name}.png")
    for name, f in GRAINS.items():
        if args and name not in args:
            continue
        h, t = f()
        a = form(h, 400 / SMALL); a[..., 2] = np.clip(t * .5 + .5, 0, 1)
        print("grain", name, save(OUT / f"grain_{name}.webp", a, 92))


if __name__ == "__main__":
    main()
