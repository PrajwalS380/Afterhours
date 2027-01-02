#!/usr/bin/env python3
"""Is this house a place for a fight? (chapter 71). Refuses a house and says where and why.

    python3 tools/kv/house/fight_check.py merchant works [--out DIR] [--write game/kv/world/street]
Needs numpy and scipy. Everything is measured on the boxes that stop bodies, not on what the plan says about itself:
a grid of 20 cm on each floor, a body 60 cm wide that steps up 45 cm.
"""
import json
import math
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "fight"), str(HERE)]

import numpy as np                                   # noqa: E402
from scipy import ndimage                            # noqa: E402
from scipy.sparse import coo_matrix                  # noqa: E402
from scipy.sparse.csgraph import connected_components, dijkstra   # noqa: E402

G = 0.2                                              # the grid
BODY, TALL, STEP = 0.28, 1.75, 0.45
EYE, CROUCH = 1.60, (0.25, 0.95)
NEAR = {}                                            # room → was the camera close there
COVER = 4.0                                          # m to the next cover, at most
MARGIN = 3.0                                         # m of ground round the house
NEED = dict(door=1.2, stairs=1.6, passage=1.8, room=30.0, side=5.0, big=80.0, ceiling=3.2, ways_in=3, sides=2, ways=2)


class Space:
    """The house as a grid: on which heights one can stand, and which spots join."""

    def __init__(self, q):
        self.q = q
        self.w, self.deep = q["size"]["wide"], q["size"]["deep"]
        self.nx = int(round((self.w + 2 * MARGIN) / G))
        self.nd = int(round((self.deep + 2 * MARGIN) / G))
        ground = dict(name="ground", x0=-MARGIN, x1=self.w + MARGIN, y0=-1.0, y1=0.0, d0=-MARGIN, d1=self.deep + MARGIN, stuff="stone", stops=99)
        self.boxes = q["boxes"] + [ground]
        self.b = np.array([[b["x0"], b["x1"], b["y0"], b["y1"], b["d0"], b["d1"]] for b in self.boxes])
        self.see = np.array([b.get("holes", 0) < 0.3 for b in self.boxes])         # what one can't look through
        self.outer = np.array([b["name"] == "wall" and any(h["outer"] and (abs((b["d0"] if h["axis"] == "x" else b["x0"]) - h["a0"]) < 0.01 and abs((b["d1"] if h["axis"] == "x" else b["x1"]) - h["a1"]) < 0.01) for h in q["holes"]) for b in self.boxes])
        self.spots()

    def at(self, i, j):
        return -MARGIN + (i + 0.5) * G, -MARGIN + (j + 0.5) * G

    def spots(self):
        """A spot is a place for two feet: something flat, a body's height free above it, and nothing within half a body's width."""
        X, D = np.meshgrid((np.arange(self.nx) + 0.5) * G - MARGIN, (np.arange(self.nd) + 0.5) * G - MARGIN, indexing="ij")
        high = self.q["size"]["storey"]
        flat = lambda b: b["name"] in ("floor", "ground", "step", "landing", "base", "crane walk", "roof", "canopy") or b.get("thing") or b["name"] == "wall" and abs(b["y1"] / high - round(b["y1"] / high)) < 0.01      # an upper outer door stands on the wall below it
        tops = {}
        for b in self.boxes:
            if flat(b):
                m = (X > b["x0"] - 0.05) & (X < b["x1"] + 0.05) & (D > b["d0"] - 0.05) & (D < b["d1"] + 0.05)
                tops.setdefault(round(b["y1"], 3), np.zeros(X.shape, bool))[m] = True
        pts = []
        for y, m in sorted(tops.items()):
            free = m.copy()
            for b in self.boxes:
                if b["y1"] > y + STEP and b["y0"] < y + TALL:
                    free &= ~((X > b["x0"] - BODY) & (X < b["x1"] + BODY) & (D > b["d0"] - BODY) & (D < b["d1"] + BODY))
                elif b["y1"] > y + 0.01 and b["y1"] <= y + STEP and b["y0"] < y + STEP:
                    free &= ~((X > b["x0"]) & (X < b["x1"]) & (D > b["d0"]) & (D < b["d1"]))        # one stands on the higher one there
            for i, j in np.argwhere(free):
                pts.append((i, j, y))
        self.p = np.array([(p[0], p[1]) for p in pts])
        self.y = np.array([p[2] for p in pts])
        self.x, self.d = self.at(self.p[:, 0], self.p[:, 1])
        cell = {}
        for k, (i, j, y) in enumerate(pts):
            cell.setdefault((i, j), []).append(k)
        a, c, l = [], [], []
        for k, (i, j, y) in enumerate(pts):
            for di, dj in ((1, 0), (0, 1), (1, 1), (1, -1)):
                for o in cell.get((i + di, j + dj), ()):
                    if abs(self.y[o] - y) <= STEP:
                        a.append(k), c.append(o), l.append(G * math.hypot(di, dj))
        n = len(pts)
        self.net = coo_matrix((l + l, (a + c, c + a)), shape=(n, n)).tocsr()
        self.cell = cell
        beside_ = np.array([sum(any(abs(self.y[o] - y) <= STEP for o in cell.get((i + di, j + dj), ())) for di in range(-2, 3) for dj in range(-2, 3)) for (i, j, y) in pts]) / 25.0
        w = 1.0 + 1.6 * (1.0 - beside_)                 # who has room walks in the middle, not along the wall
        m = self.net.tocoo()
        self.walk = coo_matrix((m.data * (w[m.row] + w[m.col]) / 2, (m.row, m.col)), shape=(n, n)).tocsr()
        _, self.part = connected_components(self.net, directed=False)
        out = np.where((self.y < 0.01) & (self.d < -2.0))[0]
        self.main = self.part == np.bincount(self.part[out]).argmax()

    def room_of(self, x, y, d):
        s = self.q["size"]["storey"]
        for r in self.q["rooms"]:
            if r["x0"] <= x <= r["x1"] and r["d0"] <= d <= r["d1"] and r["floor"] * s - 0.05 <= y < r["floor"] * s + s * 0.62:
                return r["id"]
        return None

    def hits(self, a, b, only=None):
        """For each pair of points: does something stand between them? a, b: (n, 3)."""
        box = self.b[self.see if only is None else only]
        out = np.zeros(len(a), bool)
        d = b - a
        inv = 1.0 / np.where(np.abs(d) < 1e-9, 1e-9, d)
        for q in box:
            lo, hi = np.array([q[0], q[2], q[4]]) + 0.005, np.array([q[1], q[3], q[5]]) - 0.005
            t0, t1 = (lo - a) * inv, (hi - a) * inv
            n, f = np.minimum(t0, t1).max(1), np.maximum(t0, t1).min(1)
            out |= (n < f) & (f > 0.0) & (n < 1.0)
        return out

    def first(self, a, way, far, only=None):
        """How far a ray gets. a, way: (n, 3)."""
        best = np.full(len(a), far)
        inv = 1.0 / np.where(np.abs(way) < 1e-9, 1e-9, way)
        for q in self.b[self.see if only is None else only]:
            lo, hi = np.array([q[0], q[2], q[4]]), np.array([q[1], q[3], q[5]])
            t0, t1 = (lo - a) * inv, (hi - a) * inv
            n, f = np.minimum(t0, t1).max(1), np.maximum(t0, t1).min(1)
            best = np.where((n < f) & (n > 0.0), np.minimum(best, n), best)
        return best


def beside(q, h):
    """The rooms on the two sides of a hole. None: outside."""
    m, got = (h["u0"] + h["u1"]) / 2, []
    for a in (h["a0"] - 0.3, h["a1"] + 0.3):
        x, d = (m, a) if h["axis"] == "x" else (a, m)
        got.append(next((r["id"] for r in q["rooms"] if r["floor"] == h["floor"] and r["x0"] - 0.01 <= x <= r["x1"] + 0.01 and r["d0"] - 0.01 <= d <= r["d1"] + 0.01), None))
    return got


def way(h):
    return h["kind"] in ("door", "shutter")


def open_sides(q):
    """Rooms that lie side by side with no wall between them: how wide the opening is."""
    out = []
    for i, a in enumerate(q["rooms"]):
        for b in q["rooms"][i + 1:]:
            if a["floor"] != b["floor"]:
                continue
            for p, r in ((a, b), (b, a)):
                for at0, at1, u0, u1, v0, v1, axis in ((p["x1"], r["x0"], p["d0"], p["d1"], r["d0"], r["d1"], "d"), (p["d1"], r["d0"], p["x0"], p["x1"], r["x0"], r["x1"], "x")):
                    lo, hi = max(u0, v0), min(u1, v1)
                    if abs(at0 - at1) < 0.01 and hi - lo > 1.0:
                        out.append((a["id"], b["id"], at0, lo, hi, axis))
    return out


# ------------------------------------------------------------------------------------------------ the rules

def measures(q, sp, bad):
    s = q["size"]["storey"]
    low = min(s - q["size"]["slab"], 99)
    if low < NEED["ceiling"]:
        bad.append("the ceiling is %.2f m high, 3.2 are needed" % low)
    for h in q["holes"]:
        if way(h) and h["u1"] - h["u0"] < NEED["door"] - 1e-6:
            bad.append("a door at %.1f on floor %d is only %.2f m wide" % (h["u0"], h["floor"], h["u1"] - h["u0"]))
    for t in q["stairs"]:
        if t["c1"] - t["c0"] < NEED["stairs"] - 1e-6:
            bad.append("the stair %s is only %.2f m wide" % (t["id"], t["c1"] - t["c0"]))
        if not 0.14 <= t["rise"] <= 0.26:
            bad.append("the stair %s climbs %.2f m with a step" % (t["id"], t["rise"]))
    areas = []
    for r in q["rooms"]:
        a, b = r["x1"] - r["x0"], r["d1"] - r["d0"]
        if r["use"] in ("stairs", "passage") or r["small"]:
            continue
        areas.append((r["id"], a * b))
        if a * b < NEED["room"] or min(a, b) < NEED["side"] - 1e-6:
            bad.append("%s is %.1f × %.1f m = %.0f m², too small for two" % (r["id"], a, b, a * b))
    if max(a for _, a in areas) < NEED["big"]:
        bad.append("no big room: the largest has %.0f m²" % max(a for _, a in areas))
    for v in q["voids"]:                               # how wide it is round a hole in the floor
        r = next((r for r in q["rooms"] if r["use"] == "passage" and r["floor"] == v["floor"] and r["x0"] <= v["x0"] and v["x1"] <= r["x1"] and r["d0"] <= v["d0"] and v["d1"] <= r["d1"]), None)
        if r:
            for name, wide in (("left", v["x0"] - r["x0"]), ("right", r["x1"] - v["x1"]), ("front", v["d0"] - r["d0"]), ("back", r["d1"] - v["d1"])):
                if 0.05 < wide < NEED["passage"] - 1e-6:
                    bad.append("%s is only %.2f m wide on its %s side" % (r["id"], wide, name))
    return areas


def ways(q, sp, bad):
    links = {r["id"]: [] for r in q["rooms"]}
    s = q["size"]["storey"]
    ins = []
    for h in q["holes"]:
        a, b = beside(q, h)
        climb = h["kind"] == "window" and h["y0"] - h["floor"] * s <= 1.1 and h["u1"] - h["u0"] >= 1.0
        if not (way(h) or climb):
            continue
        for p, r in ((a, b), (b, a)):
            if p:
                links[p].append((r or "outside", h["kind"], h["floor"]))
        if None in (a, b) and (a or b):
            ins.append((h["kind"], h["floor"], h["axis"], h["a0"], a or b))
    for a, b, *_ in open_sides(q):
        links[a].append((b, "open", 0))
        links[b].append((a, "open", 0))
    for r in q["rooms"]:
        for t in q["stairs"]:
            c = ((t["u"] + t["u"] + t["way"] * t["going"] * t["steps"]) / 2, (t["c0"] + t["c1"]) / 2)
            x, d = c if t["axis"] == "x" else c[::-1]
            if r["x0"] <= x <= r["x1"] and r["d0"] <= d <= r["d1"] and (abs(t["y0"] - r["floor"] * s) < 0.1 or abs(t["y1"] - r["floor"] * s) < 0.1 and r["floor"] > 0):
                links[r["id"]].append(("floor %d" % (r["floor"] + (1 if abs(t["y0"] - r["floor"] * s) < 0.1 else -1)), "stair", 0))
    for id_, l in links.items():
        doors = [q_ for q_ in l if q_[1] != "window"]
        if len(l) < NEED["ways"] or not doors:
            bad.append("%s has %d way(s): a dead end" % (id_, len(l)))
    ground = [i for i in ins if i[0] != "window" and i[1] == 0]
    sides = {(i[2], round(i[3], 1)) for i in ins if i[0] != "window"}
    high = [i for i in ins if i[1] > 0]
    if len(ground) < NEED["ways_in"] or len(sides) < NEED["sides"] or not high:
        bad.append("ways in: %d doors on the ground, %d sides, %d high ones" % (len(ground), len(sides), len(high)))
    return links, ground, sides, high


def walks(q, sp, bad):
    """Can a body really get into every room, out of it another way, and past others? Measured with bodies of three widths."""
    s = q["size"]["storey"]
    share = {}
    for r in q["rooms"]:
        m = np.array([sp.room_of(x, y, d) == r["id"] for x, y, d in zip(sp.x, sp.y, sp.d)]) if len(sp.x) else []
        on = m & (np.abs(sp.y - r["floor"] * s) < 0.02)
        r["spots"] = np.where(on & sp.main)[0]
        lost = np.where(on & ~sp.main)[0]
        area = len(r["spots"]) * G * G
        share[r["id"]] = area
        if len(r["spots"]) == 0:
            bad.append("nobody gets into %s" % r["id"])
        elif len(lost) * G * G > 0.6:
            bad.append("%s: %.1f m² of floor that nobody can reach, at x %.1f d %.1f" % (r["id"], len(lost) * G * G, sp.x[lost].mean(), sp.d[lost].mean()))
    # holes in walls as they are, with the furniture beside them: how wide is it really?
    for h in q["holes"]:
        if not way(h) or h.get("down", 0) > 0:
            continue
        y = h["y0"]
        lo, hi = h["a0"] - 0.6, h["a1"] + 0.6
        us = np.arange(h["u0"] + 0.025, h["u1"], 0.05)
        free = np.ones(len(us), bool)
        for b in sp.boxes:
            if b["y1"] > y + STEP and b["y0"] < y + TALL and not (b["name"] == "rail" and h["outer"] is False and b.get("stuff") == "x"):
                a0, a1, u0, u1 = (b["d0"], b["d1"], b["x0"], b["x1"]) if h["axis"] == "x" else (b["x0"], b["x1"], b["d0"], b["d1"])
                if a1 > lo and a0 < hi:
                    free &= ~((us > u0) & (us < u1))
        run = max((len(k) for k in "".join("1" if f else "0" for f in free).split("0")), default=0) * 0.05
        if run < NEED["door"] - 0.06:
            bad.append("the door at %s %.1f, %.1f on floor %d has only %.2f m free between the things beside it" % (h["axis"], h["u0"], h["a0"], h["floor"], run))
    return share


def cover(q, sp, bad, most=500):
    """From every point of a floor: for each door and window that sees you, is there something within 4 m that hides you from it?"""
    s = q["size"]["storey"]
    rng = np.random.default_rng(71)
    told, worst = {}, []
    opens = open_sides(q)
    for r in q["rooms"]:
        ids = r["spots"]
        if len(ids) == 0:
            continue
        y = r["floor"] * s
        eyes = []
        for h in q["holes"]:
            if r["id"] in beside(q, h):
                m = (h["a0"] + h["a1"]) / 2
                eyes.append([(u, m) if h["axis"] == "x" else (m, u) for u in (h["u0"] + 0.3, (h["u0"] + h["u1"]) / 2, h["u1"] - 0.3)])
        for a, b, at, lo, hi, axis in opens:
            if r["id"] in (a, b):
                parts = max(1, round((hi - lo) / 2.0))             # one person stands in one place of a wide opening
                for k in range(parts):
                    a_, z_ = lo + (hi - lo) * k / parts, lo + (hi - lo) * (k + 1) / parts
                    eyes.append([(u, at) if axis == "x" else (at, u) for u in (a_ + 0.3, (a_ + z_) / 2, z_ - 0.3)])
        P = np.stack([sp.x[ids], np.full(len(ids), y), sp.d[ids]], 1)
        sub = sp.net[ids][:, ids]
        far = np.zeros(len(ids))
        hidden_all = np.ones(len(ids), bool)
        for e in eyes:
            seen, stands = np.zeros(len(ids), bool), np.zeros(len(ids), bool)
            for x, d in e:
                a = np.tile([x, y + EYE, d], (len(ids), 1))
                for z in CROUCH:
                    seen |= ~sp.hits(a, P + [0, z, 0])
                stands |= ~sp.hits(a, P + [0, 1.5, 0])
            hidden_all &= ~seen
            safe = np.where(~seen)[0]
            if len(safe) == 0:
                far[stands] = 99.0
                continue
            dist = dijkstra(sub, indices=safe, min_only=True, limit=12.0)
            dist = np.where(np.isfinite(dist), dist, 99.0)
            far = np.maximum(far, np.where(stands, dist, 0.0))
        r["far"], r["nowhere"] = far, hidden_all
        told[r["id"]] = (float(np.mean(far <= COVER)), float(min(far.max(), 99)))
    for f in range(q["size"]["floors"]):
        rooms = [r for r in q["rooms"] if r["floor"] == f and len(r["spots"])]
        x = np.concatenate([sp.x[r["spots"]] for r in rooms])
        d = np.concatenate([sp.d[r["spots"]] for r in rooms])
        far = np.concatenate([r["far"] for r in rooms])
        pick = rng.permutation(len(far))[:most]
        n = int((far[pick] > COVER).sum())
        k = far.argmax()
        worst.append((f, len(pick), n, float(min(far.max(), 99)), float(x[k]), float(d[k])))
        if n:
            bad.append("floor %d: %d of %d points have no cover within 4 m, the worst %.1f m at x %.1f d %.1f" % (f, n, len(pick), min(far.max(), 99), x[k], d[k]))
    for r in q["rooms"]:                                  # rule 3: no place where nobody at all sees you from an opening
        if len(r["spots"]) and r["nowhere"].mean() > 0.25:
            bad.append("%s: a quarter of it is seen from no door or window (%d %%)" % (r["id"], round(r["nowhere"].mean() * 100)))
    return told, worst


def people(q, sp, bad, seconds=180, many=8, seed=1):
    """Eight of a very simple kind fight for three minutes: they look for each other, run, take cover, shoot what they see. Whoever falls
    comes in again from outside or in a room where nobody is. It asks the house, not the computer players of the game: those walk in kv_fight_house.tscn."""
    rng = np.random.default_rng(seed)
    dt, n = 0.2, len(sp.x)
    room = np.array([sp.room_of(x, y, d) or "" for x, y, d in zip(sp.x, sp.y, sp.d)])
    inner = np.where(sp.main & (room != ""))[0]
    names = sorted(set(room[inner]) - {r["id"] for r in q["rooms"] if r["use"] == "stairs"})          # nobody goes to a stair to stay there
    by = {r: inner[room[inner] == r] for r in names}
    outer = np.where(sp.main & (room == "") & (sp.y < 0.01))[0]
    pos = rng.choice(outer, many)
    life, goal, path = np.full(many, 100.0), [None] * many, [[] for _ in range(many)]
    look = rng.uniform(0, 2 * math.pi, many)
    still, stuck, left, shy = np.zeros(many), 0, np.zeros(many), np.zeros(many)
    falls, close, all_, cut = {}, 0, 0, 0
    trees = {}

    def way_to(a, b):
        if b not in trees:
            if len(trees) > 400:
                trees.clear()
            trees[b] = dijkstra(sp.walk, indices=b, return_predecessors=True)[1]
        out, k, t = [], a, trees[b]
        while k != b and k >= 0 and len(out) < 900:
            k = t[k]
            out.append(k)
        return out if k == b else []

    for step in range(int(seconds / dt)):
        X = np.stack([sp.x[pos], sp.y[pos], sp.d[pos]], 1)
        ia, ib = np.triu_indices(many, 1)
        clear = ~sp.hits(X[ia] + [0, EYE, 0], X[ib] + [0, 1.1, 0]) & (np.linalg.norm(X[ia] - X[ib], axis=1) < 25)
        sees = [[] for _ in range(many)]
        for a, b, c in zip(ia, ib, clear):
            if c:
                sees[a].append(b), sees[b].append(a)
        for i in range(many):
            foe = min(sees[i], key=lambda o: np.linalg.norm(X[i] - X[o])) if sees[i] else None
            if foe is not None:
                v = X[foe] - X[i]
                look[i] = math.atan2(v[2], v[0])
                far = float(np.linalg.norm(v))
                if rng.random() < dt * 1.1 * max(0.12, 0.62 - far * 0.022):
                    life[foe] -= 24
                    shy[foe] = 2.5
                    if life[foe] <= 0:
                        at = str(room[pos[foe]]) or "outside"
                        falls[at] = falls.get(at, 0) + 1
                        here = set(room[pos])
                        calm = [r for r in names if r not in here] or names
                        pos[foe] = rng.choice(outer if rng.random() < 0.5 else by[calm[rng.integers(len(calm))]])
                        life[foe], path[foe], shy[foe] = 100.0, [], 0
                        X[foe] = [sp.x[pos[foe]], sp.y[pos[foe]], sp.d[pos[foe]]]
                        continue
            if not path[i]:
                # somebody hurt goes round, others go where the noise is, or through the house
                if foe is not None and shy[i] <= 0 and life[i] > 40:
                    goal[i] = pos[foe]
                else:
                    goal[i] = rng.choice(by[names[rng.integers(len(names))]])
                path[i] = way_to(pos[i], goal[i])
            speed = 1.6 if foe is not None and shy[i] <= 0 else 4.5
            left[i] += speed * dt
            was = pos[i]
            while path[i] and left[i] > 0:
                k = path[i][0]
                step_ = math.hypot(sp.x[k] - sp.x[pos[i]], sp.d[k] - sp.d[pos[i]])
                other = [o for o in range(many) if o != i and abs(sp.y[pos[o]] - sp.y[k]) < 1.0 and math.hypot(sp.x[k] - sp.x[pos[o]], sp.d[k] - sp.d[pos[o]]) < 0.5]
                if other and still[i] < 0.4:                 # they push past each other after 0.4 s
                    left[i] = 0
                    break
                if left[i] < step_:
                    break
                left[i] -= step_
                if foe is None:
                    look[i] += 0.35 * math.remainder(math.atan2(sp.d[k] - sp.d[pos[i]], sp.x[k] - sp.x[pos[i]]) - look[i], 2 * math.pi)
                pos[i] = k
                path[i].pop(0)
            still[i] = still[i] + dt if pos[i] == was else 0.0
            if still[i] > 4.0:
                stuck += 1
                still[i], path[i] = 0.0, []
            shy[i] -= dt
            life[i] = min(100.0, life[i] + 2 * dt)
        inn = [i for i in range(many) if room[pos[i]] != ""]
        if inn:
            a = np.stack([sp.x[pos[inn]], sp.y[pos[inn]] + 1.75, sp.d[pos[inn]]], 1)
            v = np.stack([-np.cos(look[inn]), np.full(len(inn), 0.12), -np.sin(look[inn])], 1)
            f = sp.first(a, v, 2.2)
            cut += int((sp.first(a, v, 2.2, sp.outer) < 1.2).sum())
            close += int((f < 1.2).sum())
            for i_, f_ in zip(inn, f):
                NEAR.setdefault(str(room[pos[i_]]), []).append(f_ < 1.2)
            all_ += len(inn)
    inside = {k: v for k, v in falls.items() if k != "outside"}
    if stuck:
        bad.append("somebody stood still for 4 s, %d times" % stuck)
    near = close / max(all_, 1)
    return inside, stuck, near, cut / max(all_, 1)


def shares(fights):
    """One fight is luck: {room: its share of the takedowns, averaged over all fights}, and [(share, room, which fight)] of the fullest room of each."""
    part = [{k: v / sum(f[0].values()) for k, v in f[0].items()} for f in fights if f[0]]
    return {k: sum(p.get(k, 0.0) for p in part) / len(part) for k in set().union(*part)}, [(max(p.values()), max(p, key=p.get), i) for i, p in enumerate(part)]


def stair_room(q, sp):
    """[(stair, m free behind its first tread, m free beyond its last)]: the camera stands there, so about 3 m are good."""
    got = []
    for st in q["stairs"]:
        end = st["u"] + st["way"] * (st["steps"] - 1) * st["going"]
        free = []
        for u, y, way_ in ((st["u"], st["y0"], -st["way"]), (end, st["y1"], st["way"])):
            at = [[u - way_ * 0.3, y + h, c] if st["axis"] == "x" else [c, y + h, u - way_ * 0.3] for c in np.linspace(st["c0"] + 0.35, st["c1"] - 0.35, 3) for h in (0.75, 1.6)]
            free.append(float(np.median(sp.first(np.array(at), np.tile([way_, 0.0, 0.0] if st["axis"] == "x" else [0.0, 0.0, way_], (len(at), 1)).astype(float), 9.0))) - 0.3)
        got.append((st["id"], free[0], free[1]))
    return got


def check(q, seeds=range(1, 25)):
    bad = []
    sp = Space(q)
    areas = measures(q, sp, bad)
    links, ground, sides, high = ways(q, sp, bad)
    share = walks(q, sp, bad)
    told, worst = cover(q, sp, bad)
    fights = [people(q, sp, bad, seed=s) for s in seeds]
    mean, fullest = shares(fights)
    k = max(mean, key=mean.get)
    if mean[k] > 1 / 3:
        bad.append("%.0f %% of the takedowns in %s, averaged over %d fights: everything happens in one room" % (mean[k] * 100, k, len(fights)))
    if np.mean([len(f[0]) for f in fights]) < 3:
        bad.append("takedowns in only %.1f rooms on average" % np.mean([len(f[0]) for f in fights]))
    pushed, near = (float(np.mean([f[k] for f in fights])) for k in (2, 3))
    if near > 0.05:
        bad.append("the camera is nearer than 1.2 m for %.1f %% of the time" % (near * 100))
    print("== camera: nearer than 1.2 m for %.1f %% of the time if every wall pushes it, %.1f %% if inner walls are cut open for it (chapter 71; a person here stands more than they run, so this is kind: what decides is the film in the real game, kv_houses_film.tscn)" % (pushed * 100, near * 100))
    print("== %s: %d rooms, %d boxes" % (q["id"], len(q["rooms"]), len(q["boxes"])))
    print("   rooms: " + ", ".join("%s %.0f m²" % a for a in areas))
    print("   ways in: %d doors on the ground, on %d sides, %d high ones; ways of a room: %s" % (len(ground), len(sides), len(high), ", ".join("%s %d" % (k, len(v)) for k, v in links.items())))
    for f, n, no, far, x, d in worst:
        print("   floor %d: %d points, %d without cover within 4 m, the farthest %.1f m" % (f, n, no, far))
    for (inside, stuck, nr, _), s in zip(fights, seeds):
        print("   fight %d: takedowns %s, stuck %d, camera close %.1f %%" % (s, dict(sorted(inside.items(), key=lambda k: -k[1])), stuck, nr * 100))
    top = max(fullest)
    print("   %d fights: most takedowns in %s, %.0f %% on average; the worst single one: fight %d, %.0f %% in %s; over a third in %d of them" % (len(fights), k, mean[k] * 100, seeds[top[2]], top[0] * 100, top[1], sum(f[0] > 1 / 3 for f in fullest)))
    print("   room behind the first and beyond the last step of each stair (3 m is good): " + ", ".join("%s %.1f / %.1f m" % t for t in stair_room(q, sp)))
    print("   camera close, room by room: " + ", ".join("%s %d%%" % (k, 100 * np.mean(v)) for k, v in NEAR.items()))
    NEAR.clear()
    for b in bad:
        print("   REFUSED: " + b)
    print("   %s" % ("PASS" if not bad else "%d faults" % len(bad)))
    return sp, bad


def main():
    import importlib
    args = sys.argv[1:]
    out = pathlib.Path(args[args.index("--out") + 1]) if "--out" in args else None
    to = pathlib.Path(args[args.index("--write") + 1]) if "--write" in args else None
    names = [a for k, a in enumerate(args) if not a.startswith("--") and (k == 0 or args[k - 1] not in ("--out", "--write"))]
    faults = 0
    for n in names:
        q = importlib.import_module(n).make().out()
        clean = json.dumps(q, separators=(",", ":"))
        sp, bad = check(q)
        faults += len(bad)
        if out:
            import draw_plan
            out.mkdir(parents=True, exist_ok=True)
            draw_plan.draw(q, sp, out / (n + "_plan.png"))
        if to and not bad:
            to.mkdir(parents=True, exist_ok=True)
            (to / (n + ".json")).write_text(clean + "\n", "utf-8")
    sys.exit(1 if faults else 0)


if __name__ == "__main__":
    main()
