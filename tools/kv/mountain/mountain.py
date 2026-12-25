"""The mountain maker (K-43): from a plan of ways (plans/<name>.json) to a mountain of 500 by 500 m, 220 m high, with ridges, gullies,
cliffs, caves and snow, whose floors lie exactly where the plan says.
   RAW=/tmp/mt python3 tools/kv/mountain/mountain.py bear      writes /tmp/mt_bear.raw for tests/tools/kv_mountain_tiles.gd and
                                                               game/kv/world/mountain/plans/bear.json for the game
   SEE=out.png …                                               only its shape from above and from the side, in seconds
Metres from its middle: x to the right, y up, z towards whoever comes. The plan's words are explained in docs/team/status-kv-agent-c.md."""
import heapq, json, os, sys, time
from multiprocessing import Pool
import numpy as np
import carve as c
import pits

c.FADE = True
REACH = 2.2                                                            # m beside a floor that it still has a say, as in KvMountain.floor_at()
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "../../../game/kv/world/mountain")
CELL = float(os.environ.get("CELL", 0.625))
SIZE, LOW, HIGH = 250.0, -8.0, 232.0
OPEN = ("path", "ledge", "gully", "ridge", "snow", "ice")            # floors under the sky
FLOOR = OPEN + ("cave",)
TALL = {"cave": 2.4}
SLAB = 40                                                             # cells


# ---------------------------------------------------------------- its shape, seen from above

def near_line(x, z, a, b):
    ab = np.array([b[0] - a[0], b[2] - a[2]], float)
    t = np.clip(((x - a[0]) * ab[0] + (z - a[2]) * ab[1]) / max(ab @ ab, 1e-6), 0, 1)
    return np.hypot(x - a[0] - ab[0] * t, z - a[2] - ab[1] * t), t


def soft(h, r):
    """Blurred over about r m."""
    n = max(int(r / CELL / 1.8), 1)
    for _ in range(3):
        for ax in (0, 1):
            p = np.concatenate([np.repeat(np.take(h, [0], ax), n + 1, ax), h, np.repeat(np.take(h, [-1], ax), n, ax)], ax)
            s = np.cumsum(p, ax, dtype=np.float64)
            k = 2 * n + 1
            h = (np.take(s, range(k, s.shape[ax]), ax) - np.take(s, range(0, s.shape[ax] - k), ax)) / k
    return h.astype(np.float32)


class Land:
    def __init__(self, plan):
        self.plan = plan
        self.rng = np.random.default_rng(plan["seed"])
        g = np.arange(int(2 * SIZE / CELL) + 1) * CELL - SIZE
        self.g = g
        self.x, self.z = np.meshgrid(g, g, indexing="ij")
        p = np.stack([self.x, self.z * 0, self.z], -1)
        s = plan["seed"]
        # no ridge runs straight
        self.wx = self.x + 9 * c.noise(p, 44, s + 1) + 3.4 * c.noise(p, 15, s + 2) + 1.2 * c.noise(p, 5.5, s + 3)
        self.wz = self.z + 9 * c.noise(p, 44, s + 4) + 3.4 * c.noise(p, 15, s + 5) + 1.2 * c.noise(p, 5.5, s + 6)
        self.p = p
        self.h = (5 + 5 * c.noise(p, 60, s + 9) + 2 * c.noise(p, 21, s + 10)).astype(np.float32)
        self.ridges()
        self.legs()
        self.ways()
        for a, b, half, _, kind, _ in self.steps:                               # a drift on a lake
            if kind == "snow":
                self.lake = self.lake * (near_line(self.x, self.z, a, b)[0] > half + 0.8)
        self.drain()
        self.cracks_()

    def crest(self, a, b, face, reach=95.0):
        """A ridge from a to b: steep below its edge, flatter further down."""
        lo = np.minimum(a, b) - reach - 14
        hi = np.maximum(a, b) + reach + 14
        i, j = [slice(*np.clip([int((lo[k] + SIZE) / CELL), int((hi[k] + SIZE) / CELL) + 1], 0, len(self.g))) for k in (0, 2)]
        if i.stop <= i.start or j.stop <= j.start:
            return
        d, t = near_line(self.wx[i, j], self.wz[i, j], a, b)
        k1, k2, L = face
        h = a[1] + (b[1] - a[1]) * t - k1 * d - k2 * L * (1 - np.exp(-d / L))
        self.h[i, j] = np.maximum(self.h[i, j], h)

    def ribs(self, line, every, long, fall, face, deep):
        """Smaller ridges go down from a ridge on both sides, and smaller ones from them."""
        rng = self.rng
        for a, b in zip(line, line[1:]):
            a, b = np.array(a, float), np.array(b, float)
            L = np.hypot(b[0] - a[0], b[2] - a[2])
            along = np.array([b[0] - a[0], 0, b[2] - a[2]]) / max(L, 1e-6)
            for side in (-1, 1):
                at = rng.uniform(0.2, 0.8) * every
                while at < L:
                    q = a + (b - a) * at / L
                    at += every * rng.uniform(0.65, 1.4)
                    out = np.array([-along[2], 0, along[0]]) * side
                    down = 1 if b[1] < a[1] else -1
                    way = out + along * down * rng.uniform(0.0, 0.8)
                    way /= np.linalg.norm(way)
                    pts, step, g = [q - np.array([0, 1.5, 0])], long / 5, fall * rng.uniform(0.85, 1.35)
                    for k in range(5):
                        turn = rng.normal() * 0.28
                        way = np.array([way[0] * np.cos(turn) - way[2] * np.sin(turn), 0, way[0] * np.sin(turn) + way[2] * np.cos(turn)])
                        n = pts[-1] + way * step
                        n[1] = pts[-1][1] - step * g * (1.25 - 0.17 * k) - max(rng.normal(), 0) * step * 0.12
                        pts.append(n)
                    for u, v in zip(pts, pts[1:]):
                        if u[1] < 0:
                            break
                        self.crest(u, v, face, 60 + max(u[1], 0) / face[0])
                    if deep:
                        self.ribs(pts[1:], every * 0.42, long * 0.34, fall * 1.15, (face[0] * 1.25, face[1], face[2] * 0.4), deep - 1)

    def ridges(self):
        face = self.plan["face"]
        for r in self.plan["ridges"]:
            for a, b in zip(r, r[1:]):
                self.crest(np.array(a, float), np.array(b, float), (face[0] * 1.45, face[1], face[2]), 420)
        for r in self.plan["ridges"]:
            self.ribs(r, 38, 150, face[0] * 0.95, (face[0] * 1.35, face[1] * 0.7, face[2] * 0.4), 1)
        # what falls off the walls lies in the hollows
        low = soft(self.h, 9)
        self.fill = np.clip((low - self.h) / 5, 0, 1)
        self.h += np.maximum(low - self.h, 0) * 0.75
        self.lake = np.zeros_like(self.h)
        for l in self.plan["lakes"]:
            t = np.radians(l.get("yaw", 0))
            u, v = self.wx * 0.4 + self.x * 0.6 - l["at"][0], self.wz * 0.4 + self.z * 0.6 - l["at"][2]
            r = np.hypot((u * np.cos(t) + v * np.sin(t)) / l["r"][0], (v * np.cos(t) - u * np.sin(t)) / l["r"][1])
            k = 1 - np.clip((r - 1.0) / 0.9, 0, 1) ** 0.8
            self.h = self.h + (l["at"][1] + np.clip(r - 1, 0, 9) * 9 - self.h) * k * k * (3 - 2 * k)
            self.lake = np.maximum(self.lake, r < 1.0)

    def legs(self):
        """[(a, b, half, tall, kind, way)] of everything one goes over, in order."""
        self.steps, seen = [], set()
        for n, pts in self.plan["ways"].items():
            for k, (a, b) in enumerate(zip(pts, pts[1:])):
                if b[4] == "climb" and "cave" in (a[4], pts[min(k + 2, len(pts) - 1)][4]):
                    b = b[:4] + ["shaft"]                     # a climb inside the mountain: nothing of it is seen from outside
                key = (tuple(a[:3]), tuple(b[:3]))
                if key in seen:
                    continue
                seen.add(key)
                self.steps.append((np.array(a[:3], float), np.array(b[:3], float), min(a[3], b[3]) if b[4] == "jump" else (a[3] + b[3]) / 2, TALL.get(b[4], 6.5), b[4], n))
        self.floors = [s[:4] for s in self.steps if s[4] in FLOOR]

    def cracks_(self):
        """Crevasses: across the leg that ends at `to`, 2.6 m wide, 5.5 m deep. At one end a trench goes from it down the slope,
        until it comes out into the open."""
        self.cracks = []
        at = lambda q: self.h[tuple(np.clip(((np.asarray(q) + SIZE) / CELL).astype(int), 0, len(self.g) - 1))]
        for q in self.plan.get("crevasses", []):
            a, b, half = next(s[:3] for s in self.steps if np.allclose(s[1], q["to"]) and s[5] == q["way"])
            up = (b - a)[[0, 2]] / np.hypot(*(b - a)[[0, 2]])
            t = np.radians(q.get("skew", 9))
            on = np.array([-up[1], up[0]])
            on = np.array([on[0] * np.cos(t) - on[1] * np.sin(t), on[0] * np.sin(t) + on[1] * np.cos(t)])
            mid, long, deep = (a + b) / 2, half + 2.4, q.get("deep", 5.5)
            best = None
            for e in (1, -1):
                from_ = mid[[0, 2]] + on * e * long
                for lean in (0, 0.35, 0.7, 1.1):                               # down, and more and more away from the way
                    way = -up * np.cos(lean) + on * e * np.sin(lean)
                    for s in np.arange(1, 26, 0.5):
                        y = mid[1] - deep + 1.0 + 0.20 * s
                        if at(from_ + way * s) < y + 0.1:
                            if best is None or s < best[0]:
                                best = (s, on * e, way)
                            break
            if best is None:
                raise SystemExit("no way out of the crevasse at %s" % mid)
            print("  a crevasse at %s, out after %.0f m" % (np.round(mid, 1), best[0]))
            self.cracks.append((mid, best[1], long, q.get("wide", 1.3), deep, best[2], best[0]))

    def ways(self):
        """The mountain comes to its ways: a ledge has a wall above and a drop below, a gully walls on both sides, a ridge none."""
        base = soft(self.h, 14)
        gx, gz = np.gradient(base, CELL)
        put, much, most = np.zeros_like(self.h), np.zeros_like(self.h), np.zeros_like(self.h)
        self.snowy = np.zeros_like(self.h)
        wide = {"path": 15, "ledge": 12, "gully": 11, "ridge": 12, "snow": 24, "ice": 8, "jump": 12, "climb": 9}
        for a, b, half, _, kind, _ in self.steps:
            if kind in ("cave", "shaft"):
                continue
            i, j = tuple(np.clip(((a + b)[[0, 2]] / 2 + SIZE) / CELL, 0, len(self.g) - 1).astype(int))
            R = max(wide[kind], min(abs(base[i, j] - (a[1] + b[1]) / 2) * (1.3 if kind in ("path", "snow", "gully", "ridge") else 0.7), 45)) + half
            d, t = near_line(self.x, self.z, a, b)
            m = d < R * 2.2
            y = a[1] + (b[1] - a[1]) * t
            ab = np.array([b[0] - a[0], b[2] - a[2]])
            L = max(np.hypot(*ab), 1e-6)
            side = ((self.x - a[0]) * -ab[1] + (self.z - a[2]) * ab[0]) / L          # + to its right hand
            e = np.maximum(d - half - 0.9, 0)
            if kind in ("ledge", "jump"):
                mid = tuple(np.clip(((a + b)[[0, 2]] / 2 + SIZE) / CELL, 0, len(self.g) - 1).astype(int))
                up = np.sign(-ab[1] * gx[mid] + ab[0] * gz[mid]) or 1.0
                s = np.clip(side / np.maximum(d, 0.3), -1, 1) * up
                wall, drop = y + np.minimum(e * 3.2, 9 + e * 0.5), y - np.minimum(e * 3.2, 9 + e * 0.5)
                k = c_smooth(s * 0.5 + 0.5)               # above it the mountain stays as high as it is, below as low
                y = np.where(e > 0, np.maximum(wall, self.h) * k + np.minimum(drop, self.h) * (1 - k), y)
            elif kind in ("path", "snow"):
                y = np.clip(self.h, y - e * 0.9, y + e * 1.5)
            elif kind == "gully":
                y = np.where(e > 0, np.maximum(y + np.minimum(e * 2.2, 7 + e * 0.3) * np.abs(np.clip(side / np.maximum(d, 0.3), -1, 1)), np.minimum(self.h, y + e * 2.2)), y)
            elif kind == "ridge":
                y = y - np.minimum(e * 1.7, 9 + e * 0.6)
            elif kind == "climb":
                n = ab / L
                s = (self.x - (a[0] + b[0]) / 2) * n[0] + (self.z - (a[2] + b[2]) / 2) * n[1]
                y = np.where(s > 0, np.where(s > 3.5, np.maximum(self.h, b[1] + np.maximum(s - 3, 0) * 0.5), b[1]), np.where(s < -4, np.minimum(self.h, a[1] + e), a[1]))
            w = np.where(m, np.exp(-(d / R) ** 2 * 1.6), 0)
            q = np.where(m, 1 / (e + 0.6) ** 2, 0) * w
            put += q * y
            much += q
            most = np.maximum(most, np.where(m, 1 - c_smooth((d - half - 1) / R), 0))
            if kind == "snow":
                self.snowy = np.maximum(self.snowy, np.clip(1.6 - d / (half + 6), 0, 1))
        to = np.where(much > 1e-9, put / np.maximum(much, 1e-9), self.h)
        self.h = (self.h + (to - self.h) * most).astype(np.float32)
        self.held = most
        # a cave has stone over it
        for a, b, half, tall, kind, _ in self.steps:
            if kind in ("cave", "shaft"):
                d, t = near_line(self.x, self.z, a, b)
                need = (max(a[1], b[1]) if kind == "shaft" else a[1] + (b[1] - a[1]) * t) + 7.5 - np.maximum(d - half - 2, 0) * 1.1
                far = np.ones_like(d)
                for q in (s for s in self.steps if s[4] in OPEN):
                    if min(abs(q[0][1] - a[1]), abs(q[1][1] - b[1])) < 12:
                        far = np.minimum(far, np.clip((near_line(self.x, self.z, q[0], q[1])[0] - q[2] - 1.2) / 2.5, 0, 1))
                self.h = np.where(need > self.h, self.h + (need - self.h) * far, self.h)

    def drain(self):
        """No hollow without a way out (only lakes): whoever falls comes down to the foot."""
        h = self.h
        n = h.shape[0]
        out = np.full(h.shape, np.inf)
        heap = []
        for i in range(n):
            for k in ((i, 0), (i, n - 1), (0, i), (n - 1, i)):
                if out[k] == np.inf:
                    out[k] = h[k]
                    heap.append((float(h[k]), k))
        heapq.heapify(heap)
        H = h.tolist()
        while heap:
            y, (i, j) = heapq.heappop(heap)
            for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if 0 <= a < n and 0 <= b < n and out[a, b] == np.inf:
                    v = max(H[a][b], y + 0.004)
                    out[a, b] = v
                    heapq.heappush(heap, (v, (a, b)))
        more = (out - h).astype(np.float32)
        self.filled = np.where(self.lake > 0, 0, more)
        self.h = np.where(self.lake > 0, h, out.astype(np.float32))
        self.steep = np.hypot(*np.gradient(soft(self.h, 2.5), CELL))
        slow = np.clip(1.25 - self.steep, 0, 1)
        white = self.plan["snow"]
        n1 = c.noise(self.p, 19, 71) * 0.5 + c.noise(self.p, 7, 72) * 0.3
        self.snow = np.clip((slow * 1.3 + self.fill * 0.6 + n1 * 0.5 + white - 0.9) * 2.2, 0, 1) * (0.35 + 0.65 * white)
        self.snow = np.maximum(np.maximum(self.snow, self.snowy), np.clip(self.filled, 0, 1) * 0.8) * (1 - self.lake)


def c_smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- its stone

def layers(p, stone, seed):
    """Hard layers stand out, soft ones lie back: that makes bands of cliff and ledge over the whole mountain."""
    a, w = np.radians([stone["dip"], stone["to"]])
    n = np.array([np.sin(a) * np.cos(w), np.cos(a), np.sin(a) * np.sin(w)])
    v = (p @ n + 2.2 * c.noise(p, 31, seed + 7) + 0.5 * c.noise(p, 9, seed + 8)) / stone["bed"]
    k = np.floor(v).astype(np.int64)
    t = v - k
    here, up = c.dice(k, k * 0, k * 0, seed + 9), c.dice(k + 1, k * 0, k * 0, seed + 9)
    s = c_smooth((t - 0.78) / 0.16)
    big = (here * (1 - s) + up * s) * 2 - 1
    v2 = v * 3.7 + 0.3
    k = np.floor(v2).astype(np.int64)
    t = v2 - k
    s = c_smooth((t - 0.7) / 0.3)
    small = (c.dice(k, k * 0, k * 0, seed + 10) * (1 - s) + c.dice(k + 1, k * 0, k * 0, seed + 10) * s) * 2 - 1
    return big + 0.28 * small


def boxes(f, step):
    """The wall one climbs, and the air before it."""
    a, b, half, _, _, _ = step
    ab = np.array([b[0] - a[0], b[2] - a[2]])
    L = np.hypot(*ab)
    n = ab / L
    s = f.near(np.minimum(a, b) - np.array([6, 3, 6]), np.maximum(a, b) + np.array([6, 5, 6]))
    if 0 in f.d[s].shape:
        return
    u = (f.x[s] - a[0]) * n[0] + (f.z[s] - a[2]) * n[1]
    v = np.abs(-(f.x[s] - a[0]) * n[1] + (f.z[s] - a[2]) * n[0])
    y = f.y[s]
    wall = L * 0.5                                     # its face stands half way between foot and head
    stone = np.maximum.reduce([wall - u, u - wall - 2.6, v - half - 1.1, y - b[1], a[1] - 2.0 - y])
    f.d[s] = np.minimum(f.d[s], stone)
    air = np.maximum.reduce([u - wall, -u - 0.4, v - half - 0.5, a[1] - y, y - b[1] - 2.6])
    f.d[s] = np.maximum(f.d[s], -air)
    top = np.maximum.reduce([u - L - 0.6, wall - 0.1 - u, v - half, b[1] - y, y - b[1] - 2.6])
    f.d[s] = np.maximum(f.d[s], -top)
    f.calm[s] = np.maximum(f.calm[s], np.minimum(stone, air) < 0.7)


def notch(f, step):
    """The gap one jumps: broken out down to 9 m below."""
    a, b, half, _, _, _ = step
    ab = np.array([b[0] - a[0], b[2] - a[2]])
    L = np.hypot(*ab)
    n = ab / L
    s = f.near(np.minimum(a, b) - np.array([8, 10, 8]), np.maximum(a, b) + np.array([8, 5, 8]))
    if 0 in f.d[s].shape:
        return
    u = np.abs((f.x[s] - (a[0] + b[0]) / 2) * n[0] + (f.z[s] - (a[2] + b[2]) / 2) * n[1])
    v = np.abs(-(f.x[s] - a[0]) * n[1] + (f.z[s] - a[2]) * n[0])
    y = f.y[s] - np.minimum(a[1], b[1])
    air = np.maximum.reduce([u - L * 0.5 + 0.3 + np.clip(-y - 0.8, 0, 9) * 0.12, v - half - 1.2 - np.clip(-y, 0, 9) * 1.2, -y - 9, y - 3.2])
    f.d[s] = np.maximum(f.d[s], -air)


def crack(f, q, seed):
    """A crevasse. Its bottom rises to one end, and from there a trench leads down the slope: whoever has fallen in walks out there."""
    mid, on, long, wide, deep, way, far = q
    r = long + far + 6
    s = f.near(mid - np.array([r, deep + 3, r]), mid + np.array([r, 8, r]))
    if 0 in f.d[s].shape:
        return
    x, y, z = f.x[s] - mid[0], f.y[s] - mid[1], f.z[s] - mid[2]
    p = np.stack([f.x[s], f.y[s] * 0.5, f.z[s]], -1)
    rough = 0.16 * c.noise(p, 1.9, seed + 42)
    bend = 0.40 * c.noise(p, 5.0, seed + 41)
    v = x * on[0] + z * on[1]
    u = np.abs(-x * on[1] + z * on[0] + bend)
    low = -deep + np.clip((v + long * 0.4) / (1.4 * long), 0, 1)
    narrow = np.clip(1.25 - np.exp(np.minimum(-(v + long) / 1.2, 3)), -3, 1)     # to nothing at its other end
    air = np.maximum.reduce([u - wide * narrow + rough, low - y, v - long - 0.9, y - 1.6])
    v = (x - on[0] * long) * way[0] + (z - on[1] * long) * way[1]
    u = np.abs(-(x - on[0] * long) * way[1] + (z - on[1] * long) * way[0] + bend * np.clip(v / 3, 0, 1))
    out = np.maximum.reduce([u - 1.25 + rough, 1.0 - deep + 0.20 * np.clip(v, 0, far) - y, -v - 1.0, v - far - 2.5, y - 4])
    air = np.minimum(air, out)
    f.d[s] = np.maximum(f.d[s], -air)
    f.calm[s] = np.maximum(f.calm[s], np.minimum(np.abs(air), 1) < 0.7)


def rims(f, land):
    """For the snow that lies over them: [m along it, half as wide to each side, height of each rim]."""
    out = []
    for mid, on, long, wide, deep, _, _ in land.cracks:
        side, rows = np.array([-on[1], on[0]]), []
        for v in np.arange(-long + 0.4, long + 0.71, 0.8):
            half, high = [], []
            for e in (-1, 1):
                u = np.arange(0.1, 2.6, 0.05)
                xz = mid[[0, 2]] + on * v + side * e * u[:, None]
                k = np.flatnonzero(c.sample(f, np.stack([xz[:, 0], np.full(len(u), mid[1] - 0.8), xz[:, 1]], 1)) < 0)
                w = float(u[k[0]]) if len(k) else 1.4
                q = mid[[0, 2]] + on * v + side * e * (w + 0.45)
                ys = np.arange(mid[1] + 2.0, mid[1] - 2.0, -0.04)
                k = np.flatnonzero(c.sample(f, np.stack([np.full(len(ys), q[0]), ys, np.full(len(ys), q[1])], 1)) < 0)
                half.append(w); high.append(float(ys[k[0]]) if len(k) else mid[1])
            rows.append([round(float(v), 2)] + [round(q, 2) for q in half + high])
        out.append({"mid": [round(float(v), 3) for v in mid], "on": [round(float(v), 4) for v in on], "long": round(float(long), 2),
                    "out": [round(float(v), 4) for v in land.cracks[len(out)][5]], "far": float(land.cracks[len(out)][6]), "rim": rows})
    return out


def vault(f, legs, seed):
    """Caves aren't corridors: a rough round hollow over the floor, wide here and narrow there."""
    for a, b, half, tall in legs:
        s = f.near(np.minimum(a, b) - np.array([half + 4, 1, half + 4]), np.maximum(a, b) + np.array([half + 4, 6.5, half + 4]))
        if 0 in f.d[s].shape:
            continue
        x, y, z = f.x[s], f.y[s], f.z[s]
        d, t = near_line(x, z, a, b)
        up = y - a[1] - (b[1] - a[1]) * t
        p = np.stack([x, y, z], -1)
        r = np.hypot(d / (half + 1.35), (up - 0.9) / 2.6)
        air = np.minimum((1 - r) * 2.2 + 0.40 * c.noise(p, 2.4, seed + 31) + 0.55 * c.noise(p, 6.0, seed + 32), up - 0.05)
        f.d[s] = np.maximum(f.d[s], air)


def slab(job):
    land, i0, i1 = job
    plan, seed = land.plan, land.plan["seed"]
    f = c.Field((land.g[i0], LOW, land.g[0]), (land.g[i1], HIGH, land.g[-1]), CELL)
    i = slice(i0, i0 + f.n[0])
    h = land.h[i][:, None, :]
    f.d = ((f.y - h) / np.sqrt(1 + np.minimum(land.steep[i], 2.5) ** 2)[:, None, :]).astype(np.float32)
    snow = np.maximum(land.snow, land.lake)[i][:, None, :]
    f.calm = np.broadcast_to(np.clip(snow * 0.9, 0, 0.97), f.n).astype(np.float32).copy()
    near = [s for s in land.steps if min(s[0][0], s[1][0]) - 12 < f.lo[0] + (f.n[0] - 1) * CELL and max(s[0][0], s[1][0]) + 12 > f.lo[0]]
    legs = [s[:4] for s in near if s[4] in FLOOR]
    keep = f.d.copy()
    if legs:
        c.floors(f, legs)
    f.d = keep
    m = np.abs(f.d) < 4.5
    p = np.stack([f.x[m], f.y[m], f.z[m]], -1)
    calm = 1 - f.calm[m]
    st = plan["stone"]
    steep = np.clip(np.broadcast_to(land.steep[i][:, None, :], f.n)[m] - 0.35, 0, 1)
    f.d[m] -= (st["step"] * layers(p, st, seed) * calm * steep).astype(np.float32)
    was, f.calm = f.calm, f.calm * 1.0
    f.calm = np.clip(f.calm + 0.35 * (1 - np.clip(land.steep[i], 0, 1))[:, None, :], 0, 1)
    c.roughen(f, 3.0)
    vault(f, [s[:4] for s in near if s[4] == "cave"], seed)
    if legs:
        c.floors(f, legs)
    for s in near:
        if s[4] in ("climb", "shaft"):
            boxes(f, s)
    for s in near:                                    # last: the round ends of two floors would close it again
        if s[4] == "jump":
            notch(f, s)
    for q in land.cracks:
        crack(f, q, seed)
    f.d[:, 0, :] = -1                                 # its foot goes on below
    return i0, f.d.astype(np.float32)


def stone(land):
    n = len(land.g)
    jobs = [(land, i, min(i + SLAB, n - 1)) for i in range(0, n - 1, SLAB)]
    f = c.Field((0, 0, 0), (1, 1, 1), 1.0)
    f.lo, f.cell, f.n = np.array([-SIZE, LOW, -SIZE]), CELL, None
    with Pool(int(os.environ.get("HANDS", 3))) as pool:
        for i0, d in pool.imap(slab, jobs):
            if f.n is None:
                f.n = np.array([n, d.shape[1], n])
                f.d = np.empty(f.n, np.float32)
            f.d[i0:i0 + d.shape[0]] = d
    return f


# ---------------------------------------------------------------- nobody gets stuck

def stuck(solid, way):
    """Cells one can come to but never leave again, as (i, j, k) rows. The same steps as in pits.py, all at once."""
    air = ~solid
    nx, ny, nz = air.shape
    land = np.zeros(air.shape, np.int16)
    for j in range(1, ny):
        land[:, j] = np.where(air[:, j] & air[:, j - 1], land[:, j - 1], j)
    room = air.copy()
    room[:, -3:] = False
    room[:, :-2] &= air[:, 1:-1] & air[:, 2:]
    stand = room & (land == np.arange(ny)[None, :, None])
    stand[:, 0] = False
    ids = np.full(air.shape, -1, np.int32)
    at = np.argwhere(stand)
    ids[stand] = np.arange(len(at))
    A, B = [], []
    for di, dk in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        i, j, k = at[:, 0] + di, at[:, 1], at[:, 2] + dk
        ok = (i >= 0) & (i < nx) & (k >= 0) & (k < nz)
        i_, k_ = np.where(ok, i, 0), np.where(ok, k, 0)
        up = ok & room[i_, np.minimum(j + 1, ny - 1), k_] & air[at[:, 0], np.minimum(j + 3, ny - 1), at[:, 2]]
        flat = ok & ~up & room[i_, j, k_]
        q = np.where(up, j + 1, j)
        go = up | flat
        to = ids[i_[go], land[i_[go], q[go], k_[go]], k_[go]]
        fr = np.flatnonzero(go)
        good = to >= 0
        A.append(fr[good]); B.append(to[good])
    A, B = np.concatenate(A), np.concatenate(B)
    start = ids[way & stand]

    def spread(first, A, B):
        o = np.argsort(A, kind="stable")
        A, B = A[o], B[o]
        head = np.searchsorted(A, np.arange(len(at) + 1))
        seen = np.zeros(len(at), bool)
        seen[first] = True
        front = np.unique(first)
        while len(front):
            n = head[front + 1] - head[front]
            e = np.repeat(head[front] - np.concatenate([[0], np.cumsum(n)[:-1]]), n) + np.arange(n.sum())
            nxt = np.unique(B[e])
            front = nxt[~seen[nxt]]
            seen[front] = True
        return seen
    seen = spread(start, A, B)
    edge = (at[:, 0] == 0) | (at[:, 0] == nx - 1) | (at[:, 2] == 0) | (at[:, 2] == nz - 1)
    good = spread(np.concatenate([start, np.flatnonzero(edge & seen)]), B, A)
    return at[seen & ~good], int(seen.sum())


def no_pits(f, land):
    way = np.zeros(f.n, bool)
    for a, b, half, tall in land.floors:
        lo, hi = np.minimum(a, b) - half - 1.5, np.maximum(a, b) + half + 1.5
        s = tuple(slice(max(int((lo[k] - f.lo[k]) / CELL), 0), min(int((hi[k] - f.lo[k]) / CELL) + 2, f.n[k])) for k in range(3))
        x, y, z = np.meshgrid(*[f.lo[k] + np.arange(s[k].start, s[k].stop) * CELL for k in range(3)], indexing="ij")
        h, edge, _ = c.blend(x.ravel(), y.ravel(), z.ravel(), land.floors_near(a, b), REACH)
        way[s] |= ((edge < 0.1) & (np.abs(y.ravel() - h) < CELL)).reshape(x.shape)
    for turn in range(40):
        bad, many = stuck(f.d < 0, way)
        if turn == 0 or len(bad) == 0:
            print("  %d places one can come to, %d without a way out" % (many, len(bad)))
        if len(bad) == 0:
            break
        f.d[bad[:, 0], bad[:, 1], bad[:, 2]] = -0.4 * CELL
        up = np.minimum(bad[:, 1] + 1, f.n[1] - 1)
        f.d[bad[:, 0], up, bad[:, 2]] = np.minimum(f.d[bad[:, 0], up, bad[:, 2]], 0.6 * CELL)
    return len(bad)


def floors_near(self, a, b):
    lo, hi = np.minimum(a, b) - 9, np.maximum(a, b) + 9
    return [s for s in self.floors if (np.maximum(s[0], s[1]) > lo).all() and (np.minimum(s[0], s[1]) < hi).all()]


Land.floors_near = floors_near


# ---------------------------------------------------------------- its skin

def piece(job):
    """One slab of the skin, as it comes. Its corners know their cell, so the next slab fits."""
    d, i0 = job
    rows = np.flatnonzero(((d[:, 1:] < 0) != (d[:, :-1] < 0)).any((0, 2)))
    j0, j1 = max(rows.min() - 2, 0), min(rows.max() + 4, d.shape[1])
    f = c.Field((0, 0, 0), (1, 1, 1), 1.0)
    f.lo, f.cell, f.d = np.array([-SIZE + i0 * CELL, LOW + j0 * CELL, -SIZE]), CELL, d[:, j0:j1]
    pts, tri, cells = c.net(f, True)
    return pts.astype(np.float32), tri.astype(np.int32), (cells + [i0, j0, 0]).astype(np.int32)


def weight(pts, legs):
    """1 where one walks, less and less further away."""
    best = np.full(len(pts), 99.0)
    for a, b, half, tall in legs:
        m = (np.abs(pts[:, 0] - (a[0] + b[0]) / 2) < abs(a[0] - b[0]) / 2 + 45) & (np.abs(pts[:, 2] - (a[2] + b[2]) / 2) < abs(a[2] - b[2]) / 2 + 45)
        if not m.any():
            continue
        q = pts[m]
        d, t = near_line(q[:, 0], q[:, 2], a, b)
        d = np.hypot(np.maximum(d - half, 0), 0.7 * np.maximum(np.abs(q[:, 1] - a[1] - (b[1] - a[1]) * t) - 1, 0))
        best[m] = np.minimum(best[m], d)
    return np.where(best < 0.4, 1.0, 0.16 * np.exp(-best / 7.0) + 0.012 * np.exp(-best / 30.0))


def skin(f, land, faces):
    n = f.n[0]
    P, T, K, off = [], [], [], 0
    for i in range(0, n - 1, SLAB):
        pts, tri, cells = piece((f.d[i:min(i + SLAB + 2, n)], i))
        P.append(pts); T.append(tri + off); K.append(cells)
        off += len(pts)
    pts, tri, cells = np.concatenate(P).astype(float), np.concatenate(T).astype(np.int64), np.concatenate(K).astype(np.int64)
    print("  %d faces as they come" % len(tri))
    # far from the ways a few cells become one before anything else: nobody sees the difference, and it takes minutes less
    far = weight(pts, land.floors)
    size = np.where(far > 0.045, 1, np.where(far > 0.0035, 2, 3))
    # one size for the whole neighbourhood, or the same corner would go two ways
    block = cells // 6
    code = (block[:, 0] * 4096 + block[:, 1]) * 4096 + block[:, 2]
    _, inv = np.unique(code, return_inverse=True)
    small = np.full(inv.max() + 1, 9)
    np.minimum.at(small, inv.ravel(), size)
    size = small[inv.ravel()]
    q = cells // size[:, None]
    code = ((q[:, 0] * 4096 + q[:, 1]) * 4096 + q[:, 2]) * 4 + size
    _, inv, many = np.unique(code, return_inverse=True, return_counts=True)
    inv = inv.ravel()
    pts = np.stack([np.bincount(inv, pts[:, k]) / many for k in range(3)], 1)
    tri = inv[tri]
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
    s = np.sort(tri, axis=1)
    _, one = np.unique(s, axis=0, return_index=True)
    tri = tri[np.sort(one)]
    print("  %d faces before thinning" % len(tri))
    pts, tri, crumbs = c.biggest(pts, tri)
    mark = snap(pts, land)
    pts, tri = c.thinner(pts, tri, faces, np.maximum(weight(pts, land.floors), mark * 40))
    mark = snap(pts, land)
    for _ in range(7):
        pts, tri, mark, more = finer(pts, tri, mark, land)
    print("  floors: %d edges are still more than 2.5 cm off" % more)
    nn, _ = c.normals(pts, tri)
    return pts, tri, nn, mark, crumbs


def finer(pts, tri, mark, land):
    """Where a floor bends, a long edge would cut the corner: such an edge gets a point in its middle, exactly on the floor."""
    e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1)
    e, inv = np.unique(e, axis=0, return_inverse=True)
    mid = (pts[e[:, 0]] + pts[e[:, 1]]) / 2
    at = np.flatnonzero((mark[e] > 0.5).any(1))              # one end is enough: at a rim the others lie on the slope
    q = mid[at].copy()
    h, edge, _ = c.blend(q[:, 0], q[:, 1], q[:, 2], land.floors, REACH)
    off = lambda x, lim: (lambda f: (f[1] < lim) & (np.abs(x[:, 1] - f[0]) > 0.025) & (np.abs(x[:, 1] - f[0]) < 0.45))(
        c.blend(x[:, 0], x[:, 1], x[:, 2], land.floors, REACH))
    both = (mark[e[at]] > 0.5).all(1)
    lim = np.where(both, 0.34, -0.15)                          # beside the way it may fall away as it likes
    bad = off(q, lim)
    a, b = pts[e[at, 0]], pts[e[at, 1]]
    bad |= off(a * 0.75 + b * 0.25, lim) | off(a * 0.25 + b * 0.75, lim)
    # a wide face can be off in its middle while all its edges are right: then its longest edge goes
    t = np.flatnonzero((mark[tri] > 0.5).any(1))
    t = t[off(pts[tri[t]].mean(1), np.where((mark[tri[t]] > 0.5).all(1), 0.34, -0.15))]
    m = inv.reshape(3, -1).T[t]
    long_ = np.linalg.norm(pts[e[m, 0]] - pts[e[m, 1]], axis=2)
    bad |= np.isin(at, m[np.arange(len(t)), long_.argmax(1)])
    bad &= edge < 0.34
    bad &= np.linalg.norm(a - b, axis=1) > 0.3
    if not bad.any():
        return pts, tri, mark, 0
    new = np.full(len(e), -1)
    new[at[bad]] = len(pts) + np.arange(bad.sum())
    q[:, 1] = h
    pts, mark = np.concatenate([pts, q[bad]]), np.concatenate([mark, np.ones(bad.sum())])
    m = new[inv.reshape(3, -1).T]                                               # middle of 01, 12, 20, or -1
    many = (m >= 0).sum(1)
    out = [tri[many == 0]]
    for k in range(3):                                                          # turn each so that its split edges come first
        a, b, d, ab, bd, da = [np.roll(tri, -k, 1)[:, i] for i in range(3)] + [np.roll(m, -k, 1)[:, i] for i in range(3)]
        one = (many == 1) & (ab >= 0)
        out += [np.stack(t, 1)[one] for t in ((a, ab, d), (ab, b, d))]
        two = (many == 2) & (ab >= 0) & (bd >= 0)
        out += [np.stack(t, 1)[two] for t in ((ab, b, bd), (a, ab, bd), (a, bd, d))]
        if k == 0:
            all_ = many == 3
            out += [np.stack(t, 1)[all_] for t in ((a, ab, da), (ab, b, bd), (da, bd, d), (ab, bd, da))]
    return pts, np.concatenate(out), mark, int(bad.sum())


def snap(pts, land):
    h, edge, _ = c.blend(pts[:, 0], pts[:, 1], pts[:, 2], land.floors, REACH)
    m = (edge < 0.34) & (np.abs(pts[:, 1] - h) < 0.45)
    pts[:, 1] = np.where(m, h, pts[:, 1])
    return m.astype(float)


def hollow(f, pts, n):
    out = np.zeros(len(pts))
    rng = np.random.default_rng(3)
    for k in range(14):
        v = rng.normal(size=3)
        v /= np.linalg.norm(v)
        v[1] = abs(v[1])
        w_ = n + v * 0.95
        w_ /= np.linalg.norm(w_, axis=1)[:, None]
        hit = np.zeros(len(pts), bool)
        for s in (0.8, 1.8, 3.4, 6.0, 10.0, 17.0):
            q = pts + n * 0.3 + w_ * s
            hit |= (c.sample(f, q) < 0) & (np.abs(q[:, 0]) < SIZE) & (np.abs(q[:, 2]) < SIZE)
        out += hit
    return out / 14


# ---------------------------------------------------------------- what the game reads

def snow_map(land):
    """How much snow lies there, 0 to 9, every 4 m: rows along z, from -x to +x."""
    n = int(round(2 * SIZE / 4.0)) + 1
    at = np.clip((np.arange(n) * 4.0 / CELL).round().astype(int), 0, land.snow.shape[0] - 1)
    m = np.clip(soft(land.snow, 2.0)[np.ix_(at, at)] * 9.99, 0, 9).astype(int)
    return ["".join(map(str, row)) for row in m]


def for_the_game(land):
    plan = land.plan
    ways, edges, climbs = {}, [], []
    for name, pts in plan["ways"].items():
        rows = []
        for k, p in enumerate(pts):
            last = pts[k - 1] if k else None
            steps = max(1, int(np.ceil(np.hypot(p[0] - last[0], p[2] - last[2]) / 2.0))) if last and p[4] in FLOOR else 1
            for s in range(1, steps + 1):
                q = [last[i] + (p[i] - last[i]) * s / steps for i in range(4)] if last else p[:4]
                if last and p[4] in FLOOR:
                    q[3] = min(q[3], (last[3] + p[3]) / 2)                     # as wide as its floor is made, land.legs()
                rows.append([round(float(v), 2) for v in q] + [p[4]])
            if last and p[4] == "climb":
                d = np.array([p[0] - last[0], p[2] - last[2]])
                L = np.hypot(*d)
                d /= L
                at = [last[0] + d[0] * L * 0.5, last[2] + d[1] * L * 0.5]
                climbs.append({"way": name, "foot": [round(float(at[0]), 2), last[1], round(float(at[1]), 2)], "head": [round(float(at[0]), 2), p[1], round(float(at[1]), 2)], "out": [round(float(-d[0]), 3), round(float(-d[1]), 3)]})
            if last and p[4] == "jump":
                d = np.array([p[0] - last[0], p[2] - last[2]])
                d /= np.linalg.norm(d)
                s_ = np.array([-d[1], d[0]]) * p[3] * 0.8
                e = np.array([p[0], p[2]]) - d * (0.0 if True else 0)
                edges.append({"way": name, "a": [round(float(e[0] - s_[0]), 2), p[1], round(float(e[1] - s_[1]), 2)], "b": [round(float(e[0] + s_[0]), 2), p[1], round(float(e[1] + s_[1]), 2)]})
        ways[name] = rows
    return {"about": "K-43. Metres from the mountain's middle. Written by tools/kv/mountain/mountain.py from plans/%s.json" % plan["name"], "name": plan["name"], "goal": plan["goal"], "stone": plan["stone"], "lakes": plan["lakes"],
            "ways": ways, "climbs": climbs, "edges": edges, "crevasses": land.rims, "snow": snow_map(land), "gaps": [[round(float(v), 3) for v in (*((a + b) / 2), *((b - a)[[0, 2]] / np.hypot(*(b - a)[[0, 2]])), np.hypot(*(b - a)[[0, 2]]) / 2 - 0.3, half + 1.2)] for a, b, half, _, k, _ in land.steps if k == "jump"], "room": c.ROOM, "legs": [[list(map(float, a)), list(map(float, b)), h, t] for a, b, h, t in land.floors]}


def check(plan):
    """What chapter 64 asks of every way."""
    for n, pts in plan["ways"].items():
        run, last = 0.0, None
        total = 0.0
        for a, b in zip(pts, pts[1:]):
            flat, up = np.hypot(b[0] - a[0], b[2] - a[2]), b[1] - a[1]
            run = flat if b[4] != last else run + flat
            last = b[4]
            total += np.hypot(flat, up)
            if b[4] in FLOOR and abs(up) > flat * np.tan(np.radians(31)):
                print("  TOO STEEP %s %s: %.0f°" % (n, b[:3], np.degrees(np.arctan2(abs(up), flat))))
            if run > 40.5:
                print("  LONG %s: %.0f m of %s up to %s" % (n, run, b[4], b[:3]))
        print("  %s: %.0f m, %d pieces, %d climbs, %d gaps" % (n, total, sum(p[4] != q[4] for p, q in zip(pts, pts[1:])), sum(p[4] == "climb" for p in pts), sum(p[4] == "jump" for p in pts)))


def see(land, to):
    from PIL import Image
    h = land.h
    gx, gz = np.gradient(h, CELL)
    n = np.stack([-gx, np.ones_like(h), -gz], -1)
    n /= np.linalg.norm(n, axis=-1)[..., None]
    l = np.array([-0.55, 0.6, 0.45]); l /= np.linalg.norm(l)
    s = np.clip(n @ l, 0, 1) * 0.8 + 0.15
    col = np.stack([s * (0.35 + 0.6 * land.snow), s * (0.33 + 0.64 * land.snow), s * (0.32 + 0.7 * land.snow)], -1)
    for a, b, half, _, kind, _ in land.steps:
        k = {"cave": (0, 0.9, 0.9), "climb": (1, 1, 0), "jump": (1, 0, 0)}.get(kind, (1, 0.5, 0))
        for t in np.linspace(0, 1, 40):
            q = a + (b - a) * t
            i, j = int((q[0] + SIZE) / CELL), int((q[2] + SIZE) / CELL)
            col[i - 1:i + 2, j - 1:j + 2] = k
    Image.fromarray((np.clip(col, 0, 1).transpose(1, 0, 2) * 255).astype(np.uint8)).save(to)


def main():
    t0 = time.time()
    plan = json.load(open(os.path.join(HERE, "plans/%s.json" % sys.argv[1])))
    print(plan["name"])
    check(plan)
    land = Land(plan)
    print("  shape %.0f s, highest %.0f m" % (time.time() - t0, land.h.max()))
    if os.environ.get("SEE"):
        return see(land, os.environ["SEE"])
    if os.environ.get("ONLY_PLAN"):
        land.rims = json.load(open(os.path.join(GAME, "plans/%s.json" % plan["name"])))["crevasses"]
        return write(land)
    kept = os.environ.get("KEEP", "") + "_%s.npy" % plan["name"]              # KEEP: its stone is kept there (1 GB), for another try with its skin
    if os.path.exists(kept):
        f = c.Field((0, 0, 0), (1, 1, 1), 1.0)
        f.lo, f.cell, f.d = np.array([-SIZE, LOW, -SIZE]), CELL, np.load(kept)
        f.n = np.array(f.d.shape)
    else:
        f = stone(land)
        print("  stone %.0f s" % (time.time() - t0), f.n)
        no_pits(f, land)
        if os.environ.get("KEEP"):
            np.save(kept, f.d)
    print("  pits %.0f s" % (time.time() - t0), flush=True)
    land.rims = rims(f, land)
    pts, tri, n, mark, crumbs = skin(f, land, int(os.environ.get("FACES", 147000)))
    deep = hollow(f, pts, n)
    i, j = [np.clip(np.round((pts[:, k] + SIZE) / CELL).astype(int), 0, len(land.g) - 1) for k in (0, 2)]
    above = pts[:, 1] > land.h[i, j] - 3.0
    white = land.snow[i, j] * above * (1 - land.lake[i, j])
    old = np.zeros(len(pts), bool)
    for mid, on, long, wide, low, way, far in land.cracks:                   # its walls are old snow all the way down
        x, z = pts[:, 0] - mid[0], pts[:, 2] - mid[2]
        a = (np.abs(x * on[0] + z * on[1]) < long + 1.5) & (np.abs(z * on[0] - x * on[1]) < wide + 1.0)
        x, z = x - on[0] * long, z - on[1] * long
        t = x * way[0] + z * way[1]
        a |= (t > -1) & (t < far + 2) & (np.abs(z * way[0] - x * way[1]) < 2.2)
        a &= np.abs(pts[:, 1] - mid[1]) < low + 2
        white, old = np.where(a, 1.0, white), old | a
    ice = np.maximum(land.lake[i, j] * above, old)                            # snow and ice at once: the shader's old, pressed snow
    print("  %d points, %d faces, %d crumbs away, %.0f s" % (len(pts), len(tri), crumbs, time.time() - t0))
    # coarser steps of each tile: the same points, fewer faces, the rims stay
    mid = pts[tri].mean(1)
    tile = (np.clip(((mid[:, 0] + SIZE) / 62.5).astype(int), 0, 7) * 8 + np.clip(((mid[:, 2] + SIZE) / 62.5).astype(int), 0, 7))
    with open(os.environ.get("RAW", "/tmp/mt") + "_" + plan["name"] + ".raw", "wb") as o:
        tiles = np.unique(tile)
        o.write(np.array([len(tiles)], "<i4").tobytes())
        left = [0, 0, 0]
        for t in tiles:
            q = tri[tile == t]
            used, inv = np.unique(q, return_inverse=True)
            q = inv.reshape(-1, 3)
            p = pts[used]
            e = np.sort(np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 0]]]), axis=1)
            e, many = np.unique(e, axis=0, return_counts=True)
            rim = np.zeros(len(p), bool)
            rim[e[many < 2].ravel()] = True
            steps = [q]
            for less in (4, 14):
                steps.append(c.thinner(p, steps[-1], max(len(q) // less, 40), None, rim, True)[1])
            o.write(np.array([t, len(p), len(steps)], "<i4").tobytes())
            o.write(p.astype("<f4").tobytes()); o.write(n[used].astype("<f4").tobytes())
            o.write(np.stack([mark[used], white[used], deep[used], 1 - ice[used]], 1).astype("<f4").tobytes())
            for k, s in enumerate(steps):
                o.write(np.array([len(s)], "<i4").tobytes()); o.write(s.astype("<i4").tobytes())
                left[k] += len(s)
    print("  %d tiles, faces %s, %.0f s" % (len(tiles), left, time.time() - t0))
    write(land)


def write(land):
    for q in land.rims:                                # only where both rims lie about as high as its middle
        good = [k for k, r in enumerate(q["rim"]) if max(abs(r[3] - q["mid"][1]), abs(r[4] - q["mid"][1])) < 1.1]
        mid = min(good, key=lambda k: abs(q["rim"][k][0]))
        a = b = mid
        while a - 1 in good:
            a -= 1
        while b + 1 in good:
            b += 1
        q["rim"] = [[float(v) for v in r] for r in q["rim"][a:b + 1]]
    os.makedirs(os.path.join(GAME, "plans"), exist_ok=True)
    with open(os.path.join(GAME, "plans/%s.json" % land.plan["name"]), "w") as o:
        json.dump(for_the_game(land), o, separators=(",", ":"))


if __name__ == "__main__":
    main()
