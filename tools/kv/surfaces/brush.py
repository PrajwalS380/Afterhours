"""The tools our surfaces are drawn with (K-05). Everything repeats at the edges."""
import numpy as np

N, SMALL = 1024, 512


def waves(n):
    f = np.fft.fftfreq(n) * n
    k = np.hypot(f[:, None], f[None])
    k[0, 0] = 1
    return k, f


def cloud(seed, slope=1.8, low=1, high=400, n=N, stretch=(1, 1)):
    """Noise with more of the large than of the small. low, high: how many waves fit across. Mean 0, spread 1.
    stretch (small, large): long along x. (large, small): long along y, like rain that runs down."""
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
