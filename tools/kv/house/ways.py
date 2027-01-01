#!/usr/bin/env python3
"""How one moves and hides in a house to fight in (K-55): measured on the same boxes and with the same grid as fight_check.py.

    python3 tools/kv/house/ways.py merchant works [--write game/kv/world/street] [--picture DIR] [--as-it-was]
Writes <house>_ways.json, in the house's own metres (x, y, d as in <house>.json):
  points  [[x, y, d, kind]]           kind: floor, door, window, stair, outside
  links   [[a, b, how, one_way]]      how: walk, door, window (climb over a sill), stair, jump (down at most 4.6 m, one way)
  cover   [[x, y, d, nx, nd, high, how]]   the side (nx, nd) it protects from, how high it is, how one fires past it: over, left, right
  places  {crates: [[x, y, d, nx, nd]], coats: [[x, y, d, nx, nd]], fires: [[x, y, d]]}   n: which way it looks
"""
import importlib
import json
import math
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "fight"), str(HERE)]

import numpy as np                                   # noqa: E402
from scipy.sparse.csgraph import connected_components, dijkstra             # noqa: E402

import fight_check                                    # noqa: E402
from fight_check import STEP, Space, way              # noqa: E402

fight_check.MARGIN = AROUND = 5.0                     # m of ground round the house: its yard stairs stand there

APART = 2.3                                          # m between two points of a floor
LINK = 3.6                                           # m, the longest straight walk between two points
DOWN = 4.6
STANDS = ("chawl", "godown")


CRATE = (1.1, 0.7)                                   # m wide and deep: the largest of KvCrateShapes.SIZES


class Net:
    def __init__(self, q):
        self.q, self.sp = q, Space(q)
        self.points, self.links = [], {}
        self.main = np.where(self.sp.main)[0]
        self.s = q["size"]["storey"]
        # how much room there is round each spot: the fewer neighbours, the nearer to something
        sp = self.sp
        self.room = np.array([sum(any(abs(sp.y[o] - sp.y[k]) <= 0.02 for o in sp.cell.get((i + a, j + b), ())) for a in range(-3, 4) for b in range(-3, 4)) / 49 for k, (i, j) in enumerate(sp.p)])

    def spot(self, x, y, d, near=0.45, up=0.3):
        """The spot of the grid for this point, or -1."""
        sp = self.sp
        m = self.main[np.abs(sp.y[self.main] - y) < up]
        if not len(m):
            return -1
        far = np.hypot(sp.x[m] - x, sp.d[m] - d)
        return int(m[far.argmin()]) if far.min() < near else -1

    def there(self, x, y, d):
        """Does one stand here, at this height?"""
        i, j = int((x + AROUND) / 0.2), int((d + AROUND) / 0.2)
        return any(abs(self.sp.y[o] - y) < 0.3 for a in (-1, 0, 1) for b in (-1, 0, 1) for o in self.sp.cell.get((i + a, j + b), ()))

    def add(self, k, kind):
        for i, p in enumerate(self.points):
            if p[0] == k:
                if kind != "floor":
                    p[1] = kind
                return i
        self.points.append([k, kind])
        return len(self.points) - 1

    def link(self, a, b, how, one=False):
        if a != b and (a, b) not in self.links and (one or (b, a) not in self.links):
            self.links[(a, b)] = [how, one]

    def straight(self, a, b):
        """Can a body walk from spot a to spot b without a turn?"""
        sp = self.sp
        n = max(2, int(math.hypot(sp.x[a] - sp.x[b], sp.d[a] - sp.d[b]) / 0.09))
        y = sp.y[a]
        for k in range(n + 1):
            x, d = sp.x[a] + (sp.x[b] - sp.x[a]) * k / n, sp.d[a] + (sp.d[b] - sp.d[a]) * k / n
            i, j = int((x + AROUND) / 0.2), int((d + AROUND) / 0.2)
            ys = [sp.y[o] for o in sp.cell.get((i, j), ()) if abs(sp.y[o] - y) <= STEP]
            if not ys:
                return False
            y = min(ys, key=lambda v: abs(v - y))
        return abs(y - sp.y[b]) <= STEP

    def weave(self):
        q, sp = self.q, self.sp
        for h in q["holes"]:                             # doors and windows
            m, c = (h["u0"] + h["u1"]) / 2, (h["a0"] + h["a1"]) / 2
            at = lambda off: (m, c + off) if h["axis"] == "x" else (c + off, m)
            if way(h):
                k = self.spot(at(0)[0], h["y0"], at(0)[1])
                if k >= 0:
                    self.add(k, "door")
            elif h["y0"] - h["floor"] * self.s <= 1.1 and h["u1"] - h["u0"] >= 1.0:
                got = []
                for sg in (-1, 1):
                    for off in (0.6, 0.8, 1.0):
                        x, d = at(sg * ((h["a1"] - h["a0"]) / 2 + off))
                        k = self.spot(x, h["floor"] * self.s, d, 0.3)
                        low = self.spot(x, 0.0, d, 0.3) if k < 0 and h["floor"] == 1 else -1
                        if k >= 0 or low >= 0:
                            got.append((k, low))
                            break
                    else:
                        got.append((-1, -1))
                (a, la), (b, lb) = got
                if a >= 0 and b >= 0:
                    self.link(self.add(a, "window"), self.add(b, "window"), "window")
                elif a >= 0 and lb >= 0:
                    self.link(self.add(a, "window"), self.add(lb, "outside"), "jump", True)
                elif b >= 0 and la >= 0:
                    self.link(self.add(b, "window"), self.add(la, "outside"), "jump", True)
        for t in q["stairs"]:                            # foot and head of each flight
            mid = (t["c0"] + t["c1"]) / 2
            ends = []
            for u, y in ((t["u"] - t["way"] * 0.35, t["y0"]), (t["u"] + t["way"] * (t["going"] * t["steps"] + 0.3), t["y1"])):
                x, d = (u, mid) if t["axis"] == "x" else (mid, u)
                k = self.spot(x, y, d, 0.8)
                if k >= 0:
                    ends.append(self.add(k, "stair"))
            if len(ends) == 2:
                self.link(*ends, "stair")
            else:
                print("   the stair", t["id"], "has no foot or no head on the grid")
        self.jumps()
        # floors: points as far from each other as they may, where there is room
        flat = [y for y, n in zip(*np.unique(sp.y[self.main].round(3), return_counts=True)) if n > 60]
        order = self.main[np.argsort(-self.room[self.main] - 1e-4 * np.sin(sp.x[self.main] * 9 + sp.d[self.main] * 7))]
        have = [(sp.x[p[0]], sp.y[p[0]], sp.d[p[0]]) for p in self.points]
        for lap, least in enumerate((0.95, 0.75, 0.5, 0.25)):
            for k in order:
                if self.room[k] < least or round(sp.y[k], 3) not in flat:
                    continue
                x, y, d = sp.x[k], sp.y[k], sp.d[k]
                if max(-x, x - sp.w, -d, d - sp.deep) > 3.6:       # further out the street and the island have ways of their own
                    continue
                if all(abs(y - b) > 1.0 or math.hypot(x - a, d - c) > APART * (1 if lap < 3 else 0.8) for a, b, c in have):
                    have.append((x, y, d))
                    self.add(int(k), "floor" if self.inside(x, d) else "outside")
        self.walks()
        self.join()

    def inside(self, x, d):
        return 0 < x < self.sp.w and 0 < d < self.sp.deep

    def jumps(self):
        """From balconies, flat roofs and galleries: over the rail or the edge, where a body lands on its feet."""
        sp, out = self.sp, []
        things = np.array([bool(b.get("thing")) or b["name"] in ("wall", "post") for b in sp.boxes])
        for k in self.main:
            y = sp.y[k]
            if y < 1.5 or abs(y / self.s - round(y / self.s)) > 0.02:
                continue
            for nx, nd in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                x, d = sp.x[k] + nx * 1.4, sp.d[k] + nd * 1.4
                if self.there(sp.x[k] + nx * 0.6, y, sp.d[k] + nd * 0.6) or self.there(x, y, d):
                    continue
                to = [o for o in sp.cell.get((int((x + AROUND) / 0.2), int((d + AROUND) / 0.2)), ()) if 1.4 < y - sp.y[o] < DOWN and sp.main[o]]
                if not to:
                    continue
                to = max(to, key=lambda o: sp.y[o])
                a, b = np.array([[sp.x[k], y + 1.35, sp.d[k]]]), np.array([[x, y + 1.35, d]])
                c = np.array([[sp.x[to], sp.y[to] + 0.4, sp.d[to]]])
                every = np.ones(len(sp.boxes), bool)
                if sp.hits(a, b, every)[0] or sp.hits(b, c, every)[0]:
                    continue
                out.append((k, to))
        kept = []
        for k, to in out:
            if all(math.hypot(sp.x[k] - sp.x[o], sp.d[k] - sp.d[o]) > 3.0 or abs(sp.y[k] - sp.y[o]) > 1 for o in kept):
                kept.append(k)
                self.link(self.add(int(k), "floor"), self.add(int(to), "outside" if not self.inside(sp.x[to], sp.d[to]) else "floor"), "jump", True)

    def walks(self):
        sp = self.sp
        ids = [p[0] for p in self.points]
        all_ = []
        for i, a in enumerate(ids):
            for j in range(i + 1, len(ids)):
                b = ids[j]
                far = math.hypot(sp.x[a] - sp.x[b], sp.d[a] - sp.d[b])
                if far < LINK and abs(sp.y[a] - sp.y[b]) <= STEP and self.straight(a, b):
                    all_.append((far, i, j))
        near = {}
        for far, i, j in all_:
            near.setdefault(i, {})[j] = far
            near.setdefault(j, {})[i] = far
        for far, i, j in sorted(all_, reverse=True):      # who has a way round that is hardly longer needs no own one
            if any(k in near[j] and near[i][k] < far and near[j][k] < far and near[i][k] + near[j][k] < far * 1.12 for k in near[i]):
                del near[i][j], near[j][i]
                continue
            self.link(i, j, "door" if "door" in (self.points[i][1], self.points[j][1]) else "walk")

    def parts(self):
        n = len(self.points)
        at = list(range(n))

        def root(i):
            while at[i] != i:
                i = at[i]
            return i
        for (a, b), (how, one) in self.links.items():
            if not one and how != "window":              # a window is no way for a computer player, nor for somebody with a wound or a full bag
                at[root(a)] = root(b)
        return [root(i) for i in range(n)]

    def join(self):
        """What doesn't hang together yet gets the way a body really takes, with a point at each turn."""
        sp = self.sp
        for _ in range(200):
            p = self.parts()
            big = max(set(p), key=p.count)
            alone = [i for i in range(len(p)) if p[i] != big]
            if not alone:
                return
            a = alone[0]
            far, pre = dijkstra(sp.walk, indices=self.points[a][0], return_predecessors=True)
            goal = min((i for i in range(len(p)) if p[i] == big), key=lambda i: far[self.points[i][0]])
            if not np.isfinite(far[self.points[goal][0]]):
                print("   nobody gets from", sp.x[self.points[a][0]], sp.y[self.points[a][0]], sp.d[self.points[a][0]])
                self.points[a][1] = "lost"
                return
            self.lay(a, goal, pre)

    def lay(self, a, goal, pre):
        """The way from point a to point goal as the grid found it (pre), with a point at each turn."""
        sp = self.sp
        path = [self.points[goal][0]]
        while path[-1] != self.points[a][0]:
            path.append(pre[path[-1]])
        path = path[::-1]
        i, was = 0, a
        while i < len(path) - 1:
            j = i + 1
            while j + 1 < len(path) and self.straight(path[i], path[j + 1]) and np.hypot(sp.x[path[i]] - sp.x[path[j + 1]], sp.d[path[i]] - sp.d[path[j + 1]]) < LINK:
                j += 1
            now = self.add(int(path[j]), "floor")
            self.link(was, now, "walk")
            i, was = j, now

    def detours(self, near=8.0):
        """[[how much further, a, b]]: points a short walk apart that the links join only by a long way round."""
        ids = np.array([p[0] for p in self.points])
        far = dijkstra(self.sp.walk, indices=ids, limit=near)[:, ids]
        n = len(ids)
        net = np.full((n, n), np.inf)
        for (a, b), (how, one) in self.links.items():
            if not one and how != "window":
                net[a, b] = net[b, a] = max(np.hypot(self.sp.x[ids[a]] - self.sp.x[ids[b]], self.sp.d[ids[a]] - self.sp.d[ids[b]]), 0.1) * (1.3 if how == "stair" else 1.0)
        net = dijkstra(np.where(np.isfinite(net), net, 0.0), directed=False)
        more = np.where(np.isfinite(far) & np.isfinite(net), net - 1.5 * far - 3.0, 0.0)
        return sorted(((float(more[a, b]), a, b) for a, b in zip(*np.nonzero(more > 0.0)) if a < b), reverse=True)

    def shorten(self):
        """A crate in the middle of a room can leave its two halves joined only round the whole house: lays what is missing."""
        for k in range(80):
            todo = self.detours()
            if not todo:
                break
            _, a, b = todo[0]
            _, pre = dijkstra(self.sp.walk, indices=self.points[a][0], return_predecessors=True, limit=9.0)
            self.lay(a, b, pre)
        return k

    # ------------------------------------------------------------------------------------------------ cover and places
    def cover(self):
        sp = self.sp
        ids = self.main[(sp.y[self.main] < 0.01) | (np.abs(sp.y[self.main] / self.s - np.round(sp.y[self.main] / self.s)) < 0.02)]
        P = np.stack([sp.x[ids], sp.y[ids], sp.d[ids]], 1)
        got = []
        for nx, nd in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            w = np.tile([float(nx), 0, float(nd)], (len(ids), 1))
            low = np.maximum(sp.first(P + [0, 0.35, 0], w, 9.0), sp.first(P + [0, 0.8, 0], w, 9.0))
            chest = sp.first(P + [0, 1.42, 0], w, 9.0)
            over = (low < 0.62) & (chest > 3.0)            # one kneels behind it and fires over it
            for k in np.nonzero(over)[0]:
                got.append((k, nx, nd, "over", low[k]))
            side = {}
            for name, sg in (("left", -1), ("right", 1)):   # one stands behind an edge and leans out
                s_ = np.array([-nd, 0, nx], float) * sg
                side[name] = sp.first(P + [0, 1.42, 0] + s_ * 0.62, w, 9.0) > 4.0
                free = sp.first(P + [0, 1.42, 0], np.tile(s_, (len(ids), 1)), 2.0) > 0.7
                side[name] &= free
            stand = (np.maximum(chest, low) < 0.62) & (sp.first(P + [0, 1.72, 0], w, 9.0) < 0.62)
            for name in side:
                for k in np.nonzero(stand & side[name])[0]:
                    got.append((k, nx, nd, name, chest[k]))
        out = []
        for k, nx, nd, how, far in sorted(got, key=lambda g: (g[4] > 0.45, g[0])):
            x, y, d = P[k]
            if any(abs(y - o[1]) < 0.5 and math.hypot(x - o[0], d - o[2]) < (1.1 if (nx, nd) == (o[3], o[4]) else 0.35) for o in out):
                continue
            a = np.array([[x, y, d]])
            high = 0.0
            for h in np.arange(0.4, 2.3, 0.1):
                if sp.first(a + [0, h, 0], np.array([[nx, 0, nd]], float), 9.0)[0] < 0.7:
                    high = h
            out.append((x, y, d, nx, nd, round(float(high) + 0.05, 2), how))
        return out

    def open_round(self, k, nx, nd, near=3.0):
        """Does one still get past when the largest crate stands here, its front to (nx, nd)? If not, what lies around it falls into two pieces of 1 m² or more."""
        sp, r = self.sp, 0.28
        u, v = np.abs((sp.x - sp.x[k]) * nx + (sp.d - sp.d[k]) * nd), np.abs((sp.x - sp.x[k]) * nd + (sp.d - sp.d[k]) * nx)
        around = (np.abs(sp.y - sp.y[k]) < 0.5) & (np.hypot(sp.x - sp.x[k], sp.d - sp.d[k]) < near)
        ids = np.nonzero(around & ~((u < CRATE[1] / 2 + r) & (v < CRATE[0] / 2 + r)))[0]
        if not len(ids):
            return False
        _, part = connected_components(sp.net[ids][:, ids], directed=False)
        _, was = connected_components(sp.net[np.nonzero(around)[0]][:, np.nonzero(around)[0]], directed=False)
        big = 1.0 / fight_check.G ** 2
        return (np.bincount(part) >= big).sum() <= (np.bincount(was) >= big).sum()

    def on_a_way(self, P):
        """Which of these places lie so close to a line people walk that a chest there stands in it?"""
        sp, r = self.sp, CRATE[1] / 2 + 0.3
        bad = np.zeros(len(P), bool)
        for (a, b), (how, _) in self.links.items():
            a, b = (np.array([sp.x[k], sp.y[k], sp.d[k]]) for k in (self.points[a][0], self.points[b][0]))
            if how in ("walk", "door") and abs(a[1] - P[0, 1]) < 0.3 and abs(b[1] - P[0, 1]) < 0.3:
                v, w = (b - a)[[0, 2]], P[:, [0, 2]] - a[[0, 2]]
                t = np.clip(w @ v / max(v @ v, 1e-9), 0, 1)
                bad |= np.hypot(*(w - t[:, None] * v).T) < r
        return bad

    def places(self):
        q, sp = self.q, self.sp
        crates, coats, fires = [], [], []
        doors = [((h["u0"] + h["u1"]) / 2, (h["a0"] + h["a1"]) / 2, h["y0"]) if h["axis"] == "x" else ((h["a0"] + h["a1"]) / 2, (h["u0"] + h["u1"]) / 2, h["y0"]) for h in q["holes"] if way(h)]
        off = lambda x, y, d: min(math.hypot(x - a, d - b) for a, b, c in doors if abs(c - y) < 1)
        every = np.ones(len(sp.boxes), bool)
        wall = np.array([b["name"] == "wall" for b in sp.boxes])
        warm = np.array([bool(b.get("thing")) and b["stuff"] in ("wood", "cloth") for b in sp.boxes])
        for r in q["rooms"]:
            y = r["floor"] * self.s
            ids = np.array([k for k in self.main if abs(sp.y[k] - y) < 0.02 and sp.room_of(sp.x[k], sp.y[k], sp.d[k]) == r["id"]])
            if not len(ids):
                continue
            P = np.stack([sp.x[ids], np.full(len(ids), y), sp.d[ids]], 1)
            clear = np.min([sp.first(P + [0, 0.4, 0], np.tile([float(a), 0, float(b)], (len(ids), 1)), 9.0, every) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))], 0)
            if r["use"] not in ("stairs",):
                n = 0
                for k in np.argsort(-self.room[ids] * 0.2 + clear * 0.5 + 100.0 * self.on_a_way(P)):     # in the way only where nothing else is left
                    x, _, d = P[k]
                    if off(x, y, d) < 1.5 or any(abs(c[1] - y) < 1 and math.hypot(x - c[0], d - c[2]) < 3.0 for c in crates):
                        continue
                    backs = [(sp.first(P[k:k + 1] + [0, 0.4, 0], np.array([[a, 0.0, b]]), 9.0, every)[0], a, b) for a, b in ((1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0))]
                    far, a, b = min(backs)
                    front = max(sp.first(P[k:k + 1] + [0, 0.4, 0], np.array([[-a, 0.0, -b]]), 9.0, every)[0], 0)
                    if far < 0.5 and front > 1.3 and self.open_round(ids[k], -a, -b):
                        crates.append((x, y, d, -a, -b))
                        n += 1
                        if n == (2 if r["use"] != "passage" else 1):
                            break
                best = None                               # a coat hangs on a wall, within reach of a door
                o = np.array([off(*p) for p in P])
                for a, b in ((1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0)):
                    w = np.tile([a, 0.0, b], (len(ids), 1))
                    hit = np.array([sp.first(P + np.array([b * s_, h, a * s_]), w, 9.0, wall) for s_ in (-0.3, 0.3) for h in (0.6, 1.7)])
                    free = sp.first(P + [0, 1.2, 0], w, 9.0, every)
                    good = np.nonzero((o > 0.9) & (o < 2.6) & (hit.max(0) < 0.6) & (np.ptp(hit, 0) < 0.01) & (free > hit.max(0) - 0.02))[0]
                    if len(good):
                        k = good[o[good].argmin()]
                        if best is None or o[k] < best[0]:
                            best = (o[k], P[k, 0] + a * hit[0, k], y + 1.65, P[k, 2] + b * hit[0, k], -a, -b)
                if best:
                    coats.append(best[1:])
            if r["floor"] == 0 and r["use"] not in ("stairs", "passage"):
                free = np.min([sp.first(P + [0, 0.3, 0], np.tile([math.cos(g), 0, math.sin(g)], (len(ids), 1)), 9.0, warm) for g in np.arange(0, 6.2, 0.4)], 0)
                near = np.array([off(*p) for p in P])
                all_ = np.min([sp.first(P + [0, h, 0], np.tile([math.cos(g), 0, math.sin(g)], (len(ids), 1)), 9.0, every) for g in np.arange(0, 6.2, 0.4) for h in (0.3, 1.1)], 0)
                good = np.minimum(np.minimum(all_, free * 0.8), near * 0.6)
                k = int(good.argmax())
                if good[k] > 0.8:
                    fires.append(tuple(P[k]))
        return dict(crates=crates, coats=coats, fires=fires)

    def out(self):
        sp = self.sp
        r = lambda v: round(float(v), 2) + 0.0
        pts = [[r(sp.x[k]), r(sp.y[k]), r(sp.d[k]), kind] for k, kind in self.points]
        return dict(id=self.q["id"], points=pts, links=[[int(a), int(b), how, int(one)] for (a, b), (how, one) in self.links.items()],
                    cover=[[r(v) if not isinstance(v, str) else v for v in c] for c in self.cover()],
                    places={k: [[r(v) for v in p] for p in l] for k, l in self.places().items()})


def picture(q, t, path):
    from PIL import Image, ImageDraw
    z, floors = 34, q["size"]["floors"]
    w, h = q["size"]["wide"] + 2 * AROUND, q["size"]["deep"] + 2 * AROUND
    im = Image.new("RGB", (int(w * z) * floors, int(h * z)), "#f4f1ea")
    g = ImageDraw.Draw(im)
    s = q["size"]["storey"]
    for f in range(floors):
        X = lambda x, d: (f * int(w * z) + (x + AROUND) * z, (h - AROUND - d) * z)
        for b in q["boxes"]:
            if b["y0"] < f * s + 1.2 and b["y1"] > f * s + 0.3:
                c = "#5b5750" if b["name"] == "wall" else "#c9b99a" if b.get("thing") else "#b9b4aa"
                a, e = X(b["x0"], b["d1"]), X(b["x1"], b["d0"])
                g.rectangle([a, e], fill=c)
        on = lambda p: f * s - 0.1 <= p[1] < f * s + s - 0.1
        for a, b, how, _ in t["links"]:
            p, o = t["points"][a], t["points"][b]
            if on(p):
                g.line([X(p[0], p[2]), X(o[0], o[2])], fill={"walk": "#3d7ea6", "door": "#2a9d8f", "window": "#e9a23b", "stair": "#7b4fa3", "jump": "#d1495b"}[how], width=3)
        for p in t["points"]:
            if on(p):
                x, y = X(p[0], p[2])
                g.ellipse([x - 4, y - 4, x + 4, y + 4], fill="#1d3557")
        for c in t["cover"]:
            if on(c):
                x, y = X(c[0], c[2])
                g.line([(x, y), (x + c[3] * 11, y - c[4] * 11)], fill="#d1495b" if c[6] == "over" else "#8f2d56", width=3)
        for k, col in (("crates", "#6a994e"), ("coats", "#bc6c25"), ("fires", "#ff6d00")):
            for p in t["places"][k]:
                if on([0, p[1] - (1.6 if k == "coats" else 0)]):
                    x, y = X(p[0], p[2])
                    g.rectangle([x - 7, y - 7, x + 7, y + 7], fill=col)
    im.save(path)


def main():
    a = sys.argv[1:]
    get = lambda n: pathlib.Path(a[a.index(n) + 1]) if n in a else None
    to, pic = get("--write"), get("--picture")
    for n in [v for i, v in enumerate(a) if not v.startswith("--") and (i == 0 or not a[i - 1].startswith("--"))]:
        q = importlib.import_module(n).make().out()
        if n in STANDS:                                       # what stands on the walks before it
            for what, x0, x1, h, z0, z1 in json.loads((HERE.parents[2] / "game/kv/world/street/street2.json").read_text())["stands"]:
                x0, x1, d0, d1 = (x0, x1, -z1, -z0) if n == "chawl" else (36.0 - x1, 36.0 - x0, z0 - 7.5, z1 - 7.5)
                q["boxes"].append(dict(name=what, x0=x0, x1=x1, y0=0.0, y1=h, d0=d0, d1=d1, stuff="wood", stops=3, thing=True))
        t = Net(q)
        t.weave()
        if "--as-it-was" in a:
            print("   detours:", len(t.detours()), [(round(m, 1), [round(float(v), 1) for v in (t.sp.x[t.points[i][0]], t.sp.y[t.points[i][0]], t.sp.d[t.points[i][0]])], [round(float(v), 1) for v in (t.sp.x[t.points[j][0]], t.sp.y[t.points[j][0]], t.sp.d[t.points[j][0]])]) for m, i, j in t.detours()[:3]])
        else:
            print("   laid", t.shorten(), "short ways that were missing")
        lost = [p for p in t.points if p[1] == "lost"]
        o = t.out()
        how = {}
        for link in o["links"]:
            how[link[2]] = how.get(link[2], 0) + 1
        print("== %s: %d points, links %s, %d cover (%d low), %s, %d lost" % (n, len(o["points"]), how, len(o["cover"]), sum(c[6] == "over" for c in o["cover"]), {k: len(v) for k, v in o["places"].items()}, len(lost)))
        if to:
            (to / (n + "_ways.json")).write_text(json.dumps(o, separators=(",", ":")) + "\n", "utf-8")
        if pic:
            picture(q, o, pic / (n + "_ways.png"))


if __name__ == "__main__":
    main()
