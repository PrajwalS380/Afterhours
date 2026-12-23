#!/usr/bin/env python3
"""Our own stored light (K-02, chapter 49): how much light of each lamp group reaches each 20 cm of every surface.

    python3 tools/kv/light/calc.py <place.json> --out <folder>      # writes <id>.light.json, <id>.light.webp, <id>.edges.png

A place is made of blocks, in the same form as the house maker writes them, and lamps:
    {"id": "room", "blocks": [["wall", x0, x1, y0, y1, z0, z1, lean, share of light thrown back], …],
     "lamps": [{"at": [x, y, z], "lumen": 450, "group": "house/N4", "kelvin": 2700, "hood": false, "size": 0.04}, …]}
Units: metres, and candela: a lamp of 1 candela gives 1 lux in 1 m. Light that is thrown back is followed three times;
the first time already guesses all later bounces, so three turns are enough.
"""
import argparse
import base64
import json
import pathlib
import sys
import time
import zlib

import numpy as np

STEP = 0.2                          # one stored value for each 20 cm
FINE = 0.025                        # along inner edges
FINE_N = 10                         # gone after 25 cm
SLOT = 64                           # longest strip, so a face is at most 12.8 m
GAP = 1.5                           # light points for people
EPS = 1e-3
GROUPS = 4                          # at one place
AXES = np.array([[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]], float)


def blocks_of(place):
    b = np.array([[q[1], q[3], q[5], q[2], q[4], q[6]] for q in place["blocks"]], float)
    back = np.array([q[8] if len(q) > 8 else 0.4 for q in place["blocks"]], float)
    return b[:, :3], b[:, 3:], back


# --- rays ---------------------------------------------------------------------------------------------------------------

def hit(lo, hi, at, way, most):
    """First block on each ray: distance (inf = none) and block. at, way: n × 3, most: n or one number."""
    n = len(at)
    best = np.full(n, np.inf)
    which = np.full(n, -1, np.int32)
    with np.errstate(divide="ignore", invalid="ignore"):
        inv = 1.0 / np.where(np.abs(way) < 1e-9, 1e-9, way)
        for k in range(len(lo)):
            a = (lo[k] - at) * inv
            b = (hi[k] - at) * inv
            near = np.minimum(a, b).max(1)
            far = np.maximum(a, b).min(1)
            ok = (near < far) & (near > EPS) & (near < best)
            best[ok] = near[ok]
            which[ok] = k
    gone = best > most
    best[gone] = np.inf
    which[gone] = -1
    return best, which


def free(lo, hi, at, to):
    """Is the way from each point to each `to` open?"""
    way = to - at
    ok = np.ones(len(at), bool)
    with np.errstate(divide="ignore", invalid="ignore"):
        inv = 1.0 / np.where(np.abs(way) < 1e-9, 1e-9, way)
        for k in range(len(lo)):
            a = (lo[k] - at) * inv
            b = (hi[k] - at) * inv
            near = np.minimum(a, b).max(1)
            far = np.maximum(a, b).min(1)
            ok &= ~((near < far) & (far > EPS) & (near < 1 - EPS))
    return ok


def near_boxes(lo, hi, a, b, reach):
    """Blocks within reach of the box a to b."""
    gap = np.maximum(np.maximum(lo - b, a - hi), 0)
    return np.nonzero((gap ** 2).sum(1) <= reach ** 2)[0]


# --- faces --------------------------------------------------------------------------------------------------------------

def faces_of(lo, hi, skip=()):
    """All sides of all blocks, cut where another block touches them. What lies inside or against another block is gone, so
    every inner edge of the place is also an edge of a face."""
    out = []
    for k in range(len(lo)):
        if k in skip:
            continue
        for axis in range(3):
            u, v = [i for i in range(3) if i != axis]
            for side in (0, 1):
                w = (hi if side else lo)[k][axis]
                probe = w + (EPS * 2 if side else -EPS * 2)
                over = np.nonzero((lo[:, axis] < probe) & (hi[:, axis] > probe) & (lo[:, u] < hi[k][u] - EPS) & (hi[:, u] > lo[k][u] + EPS)
                                  & (lo[:, v] < hi[k][v] - EPS) & (hi[:, v] > lo[k][v] + EPS))[0]
                same = [j for j in np.nonzero(np.abs((hi if side else lo)[:, axis] - w) < EPS)[0] if j < k]     # two tops in one plane: the first has it
                over = [int(j) for j in over if j != k] + same
                for u0, u1, v0, v1 in _cut(lo[k][u], hi[k][u], lo[k][v], hi[k][v], [(lo[j][u], hi[j][u], lo[j][v], hi[j][v]) for j in over]):
                    for a0, a1 in _parts(u0, u1):
                        for b0, b1 in _parts(v0, v1):
                            out.append(dict(block=k, axis=axis, side=side, w=w, u=u, v=v, u0=a0, u1=a1, v0=b0, v1=b1))
    return out


def _parts(a, b):
    n = max(1, int(np.ceil((b - a) / (SLOT * STEP) - 1e-6)))
    e = np.linspace(a, b, n + 1)
    return list(zip(e[:-1], e[1:]))


def _cut(u0, u1, v0, v1, holes):
    holes = [h for h in holes if h[0] < u1 - EPS and h[1] > u0 + EPS and h[2] < v1 - EPS and h[3] > v0 + EPS]
    if not holes:
        return [(u0, u1, v0, v1)]
    clean = lambda list_: [e for i, e in enumerate(list_) if i == 0 or e - list_[i - 1] > EPS]
    us = clean(sorted({u0, u1, *[min(max(e, u0), u1) for h in holes for e in h[:2]]}))
    vs = clean(sorted({v0, v1, *[min(max(e, v0), v1) for h in holes for e in h[2:]]}))
    rows = []
    for a, b in zip(vs, vs[1:]):
        m = (a + b) / 2
        run = []
        for c, d in zip(us, us[1:]):
            q = (c + d) / 2
            if any(h[0] < q < h[1] and h[2] < m < h[3] for h in holes):
                continue
            if run and abs(run[-1][1] - c) < EPS:
                run[-1][1] = d
            else:
                run.append([c, d])
        rows.append((a, b, run))
    out = []                                             # rows with the same open parts become one
    for a, b, run in rows:
        for c, d in run:
            same = next((o for o in out if abs(o[3] - a) < EPS and abs(o[0] - c) < EPS and abs(o[1] - d) < EPS), None)
            if same:
                same[3] = b
            else:
                out.append([c, d, a, b])
    return [tuple(o) for o in out]


def spots(f, nu, nv, off=(0.0, 0.0)):
    """Points on a face, a little in front of it: nv × nu."""
    u = f["u0"] + (np.arange(nu) + 0.5 + off[0]) / nu * (f["u1"] - f["u0"])
    v = f["v0"] + (np.arange(nv) + 0.5 + off[1]) / nv * (f["v1"] - f["v0"])
    p = np.zeros((nv, nu, 3))
    p[..., f["u"]] = u[None, :]
    p[..., f["v"]] = v[:, None]
    p[..., f["axis"]] = f["w"] + (EPS if f["side"] else -EPS) * 2
    return p.reshape(-1, 3)


def normal(f):
    n = np.zeros(3)
    n[f["axis"]] = 1 if f["side"] else -1
    return n


# --- light --------------------------------------------------------------------------------------------------------------

def candela(lamp):
    return lamp["lumen"] / (2 * np.pi if lamp.get("hood") else 4 * np.pi)


def reach_of(lamp):
    return lamp.get("reach", float(np.sqrt(candela(lamp) / 0.03)))          # beyond it less than 0.03 lux


def direct(lo, hi, lamps, groups, at, n, samples=4):
    """Light straight from the lamps: points × groups. n: one normal for all, or one for each point."""
    out = np.zeros((len(at), len(groups)))
    n = np.broadcast_to(n, at.shape)
    a, b = at.min(0), at.max(0)
    for i, l in enumerate(lamps):
        p = np.array(l["at"], float)
        r = reach_of(l)
        if (np.maximum(np.maximum(a - p, p - b), 0) ** 2).sum() > r * r:
            continue
        k = near_boxes(lo, hi, np.minimum(a, p), np.maximum(b, p), 0.0)
        size = l.get("size", 0.04)
        for s in range(samples):
            q = p + size * _ball(samples)[s]
            way = q - at
            d2 = (way ** 2).sum(1)
            d = np.sqrt(d2)
            cos = (way * n).sum(1) / d
            lit = np.nonzero((cos > 0) & (d < r))[0]
            if l.get("hood"):
                lit = lit[way[lit, 1] > 0]                 # light goes only down
            if not len(lit):
                continue
            ok = lit[free(lo[k], hi[k], at[lit], np.broadcast_to(q, (len(lit), 3)))]
            fade = (1 - (d[ok] / r) ** 4) ** 2             # the same soft end as the engine's lamps
            out[ok, groups.index(l["group"])] += candela(l) * cos[ok] / d2[ok] * fade / samples
    return out


def _ball(n):
    i = np.arange(n) + 0.5
    y = 1 - 2 * i / n
    a = i * 2.399963
    r = np.sqrt(1 - y * y)
    return np.stack([r * np.cos(a), y, r * np.sin(a)], 1)


def half_ball(n, turn=0.0):
    """Directions over a surface that looks along +x, denser towards x, so each counts the same."""
    i = np.arange(n) + 0.5
    r = np.sqrt(i / n)
    a = i * 2.399963 + turn
    return np.stack([np.sqrt(1 - r * r), r * np.cos(a), r * np.sin(a)], 1)


def turned(d, f):
    out = np.empty_like(d)
    out[..., f["axis"]] = d[..., 0] * (1 if f["side"] else -1)
    out[..., f["u"]] = d[..., 1]
    out[..., f["v"]] = d[..., 2]
    return out


class Stored:
    """Direct light of every face, to be looked up where a ray ends."""

    def __init__(self, faces, light, back):
        self.faces, self.light, self.back = faces, light, back
        self.by = {}
        for i, f in enumerate(faces):
            self.by.setdefault((f["block"], f["axis"], f["side"]), []).append(i)

    def thrown_back(self, at, which, way):
        """Light that comes back from where rays ended: rays × groups."""
        out = np.zeros((len(at), self.light[0].shape[2]))
        ok = np.nonzero(which >= 0)[0]
        if not len(ok):
            return out
        p, k = at[ok], which[ok]
        axis = np.empty(len(ok), int)
        side = np.empty(len(ok), int)
        best = np.full(len(ok), np.inf)
        for a in range(3):
            for s in (0, 1):
                gap = np.abs(p[:, a] - (self.hi if s else self.lo)[k, a])
                gap = np.where((way[ok, a] < 0) == bool(s), gap, np.inf)
                m = gap < best
                best[m], axis[m], side[m] = gap[m], a, s
        code = k * 6 + axis * 2 + side
        order = np.argsort(code, kind="stable")
        cuts = np.nonzero(np.diff(code[order]))[0] + 1
        for part in np.split(order, cuts):
            key = (int(k[part[0]]), int(axis[part[0]]), int(side[part[0]]))
            for i in self.by.get(key, ()):
                f, e = self.faces[i], self.light[i]
                u, v = p[part, f["u"]], p[part, f["v"]]
                m = (u >= f["u0"] - EPS) & (u <= f["u1"] + EPS) & (v >= f["v0"] - EPS) & (v <= f["v1"] + EPS)
                if m.any():
                    nv, nu = e.shape[:2]
                    iu = np.clip(((u[m] - f["u0"]) / (f["u1"] - f["u0"]) * nu).astype(int), 0, nu - 1)
                    iv = np.clip(((v[m] - f["v0"]) / (f["v1"] - f["v0"]) * nv).astype(int), 0, nv - 1)
                    out[ok[part[m]]] = e[iv, iu] * self.back[key[0]]
        return out


def bounced(lo, hi, back, stored, at, ways, far=14.0):
    """Mean of what comes back over all directions. at: n × 3, ways: n × m × 3. Also how much of it all is thrown back."""
    n, m = ways.shape[:2]
    k = near_boxes(lo, hi, at.min(0), at.max(0), far)
    p = np.repeat(at, m, 0)
    w = ways.reshape(-1, 3)
    d, which = hit(lo[k], hi[k], p, w, far)
    which = np.where(which >= 0, k[np.maximum(which, 0)], -1) if len(k) else which
    end = p + w * np.where(np.isfinite(d), d, 0)[:, None]
    e = stored.thrown_back(end, which, w).reshape(n, m, -1)
    return e, np.where(which >= 0, back[np.maximum(which, 0)], 0.0).reshape(n, m)


# --- a whole place ------------------------------------------------------------------------------------------------------

def light(place, rays=64, turns=3, say=lambda *_: None):
    lo, hi, back = blocks_of(place)
    lamps = place["lamps"]
    groups = sorted({l["group"] for l in lamps})
    faces = faces_of(lo, hi, {i for i, q in enumerate(place["blocks"]) if q[0] == "sky"})
    say("%d faces" % len(faces))
    first = []
    for f in faces:
        nu = max(1, round((f["u1"] - f["u0"]) / STEP))
        nv = max(1, round((f["v1"] - f["v0"]) / STEP))
        e = np.zeros((nu * nv, len(groups)))
        for off in ((-0.25, -0.25), (0.25, 0.25), (-0.25, 0.25), (0.25, -0.25)):       # four points in each 20 cm
            e += direct(lo, hi, lamps, groups, spots(f, nu, nv, off), normal(f), 2) / 4
        first.append(e.reshape(nv, nu, -1))
    say("direct light")
    st = Stored(faces, first, back)
    st.lo, st.hi = lo, hi
    whole = first
    for turn in range(turns):                                # each turn starts from the light of the last one
        rest = []
        for i, f in enumerate(faces):
            nv, nu = first[i].shape[:2]
            at = spots(f, nu, nv)
            extra = np.zeros((nv * nu, len(groups)))
            fan = turned(np.stack([half_ball(rays, t) for t in np.arange(7) * 0.9 + turn * 0.4]), f)
            for a in range(0, len(at), 2048):
                q = at[a:a + 2048]
                r, b = bounced(lo, hi, back, st, q, fan[np.arange(a, a + len(q)) % 7])         # neighbours look in other directions
                extra[a:a + 2048] = r.mean(1) if turn else r.mean(1) / (1 - np.minimum(b.mean(1), 0.85))[:, None]      # a first guess of all later bounces
            rest.append(_calm(extra.reshape(nv, nu, -1)))
        whole = [e + r for e, r in zip(first, rest)]
        st.light = whole
        say("light thrown back, turn %d" % (turn + 1))
    return dict(lo=lo, hi=hi, back=back, groups=groups, faces=faces, first=first, whole=whole, stored=st, lamps=lamps)


def _calm(e):
    """Takes the grain of the few rays out: light that was thrown back changes slowly."""
    p = np.pad(e, ((1, 1), (1, 1), (0, 0)), "edge")
    return (4 * p[1:-1, 1:-1] + 2 * (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) + p[:-2, :-2] + p[:-2, 2:] + p[2:, :-2] + p[2:, 2:]) / 16


def soft(e, x, y):
    """Stored values softly joined, as the phone does it. x, y in cells, 0 = middle of the first one."""
    x = np.clip(x, 0, e.shape[1] - 1)
    y = np.clip(y, 0, e.shape[0] - 1)
    x0, y0 = x.astype(int), y.astype(int)
    x1, y1 = np.minimum(x0 + 1, e.shape[1] - 1), np.minimum(y0 + 1, e.shape[0] - 1)
    s, t = (x - x0)[..., None], (y - y0)[..., None]
    if e.ndim == 2:
        s, t = s[..., 0], t[..., 0]
    return (e[y0, x0] * (1 - s) + e[y0, x1] * s) * (1 - t) + (e[y1, x0] * (1 - s) + e[y1, x1] * s) * t


def shine(L, f, at, rays):
    """All light at points of one face, worked out anew: points × groups."""
    e = direct(L["lo"], L["hi"], L["lamps"], L["groups"], at, normal(f), 8)
    for a in range(0, len(at), 2048):
        q = at[a:a + 2048]
        r, _ = bounced(L["lo"], L["hi"], L["back"], L["stored"], q, np.broadcast_to(turned(half_ball(rays), f), (len(q), rays, 3)))
        e[a:a + 2048] += r.mean(1)
    return e


def edges(L, rays=64):
    """The thin dark line where things meet: for each side of a face with something standing at it, 10 values across (every
    2.5 cm) and one for each 20 cm along. The value says how much of the stored 20 cm light is really there: under a table's
    leg little, in a bright corner nearly all. Returns {(face, side): 10 × n}. Sides: u0, u1, v0, v1."""
    lo, hi = L["lo"], L["hi"]
    out = {}
    for i, f in enumerate(L["faces"]):
        whole = L["whole"][i]
        nv, nu = whole.shape[:2]
        size = {"u": f["u1"] - f["u0"], "v": f["v1"] - f["v0"]}
        cells = {"u": nu, "v": nv}
        for side in range(4):
            along, across = ("v", "u") if side < 2 else ("u", "v")
            n = cells[along]
            d = np.minimum((np.arange(FINE_N) + 0.5) * FINE, size[across] * 0.98)
            pos = {along: np.repeat((np.arange(n) + 0.5) / n * size[along], FINE_N), across: np.tile(d if side % 2 == 0 else size[across] - d, n)}
            at = np.zeros((n * FINE_N, 3))
            at[:, f["axis"]] = f["w"] + (EPS if f["side"] else -EPS) * 2
            for g in "uv":
                at[:, f[g]] = f[g + "0"] + pos[g]
            beyond = at[::FINE_N].copy()                    # is there anything right at the edge?
            beyond[:, f[across]] += (-1 if side % 2 == 0 else 1) * FINE
            beyond[:, f["axis"]] += (1 if f["side"] else -1) * 0.02
            if not ((lo[None] < beyond[:, None]) & (hi[None] > beyond[:, None])).all(2).any():
                continue
            was = soft(whole, pos["u"] / size["u"] * nu - 0.5, pos["v"] / size["v"] * nv - 0.5).sum(1)
            if was.max() < 0.01:
                continue
            real = shine(L, f, at, rays).sum(1)
            r = ((real + 0.002) / (was + 0.002)).reshape(n, FINE_N)
            fade = np.clip((FINE_N - np.arange(FINE_N)) / 3.0, 0, 1)        # joins the 20 cm light without a step
            out[(i, side)] = np.clip(1 + (r - 1) * fade, 0, 2).T
    return out


def points(L, rays=128, top=None):
    """Light points every 1.5 m for people: light from six sides (+x −x +y −y +z −z) for each group."""
    lo, hi = L["lo"], L["hi"]
    a = lo.min(0)
    b = hi.max(0)
    if top is not None:
        b[1] = min(b[1], top)
    n = np.maximum(((b - a) / GAP).astype(int), 1)
    grid = np.stack(np.meshgrid(*[a[i] + (np.arange(n[i]) + 0.5) * GAP for i in range(3)], indexing="ij"), -1).reshape(-1, 3)
    solid = np.zeros(len(grid), bool)
    for k in range(len(lo)):
        solid |= ((grid > lo[k] - 0.05) & (grid < hi[k] + 0.05)).all(1)
    e = np.zeros((len(grid), 6, len(L["groups"])))
    ways = _ball(rays)
    for s in range(0, len(grid), 512):
        i = np.arange(s, min(s + 512, len(grid)))
        i = i[~solid[i]]
        if not len(i):
            continue
        for x in range(6):
            e[i, x] = direct(lo, hi, L["lamps"], L["groups"], grid[i], AXES[x], 2)
        r, _ = bounced(lo, hi, L["back"], L["stored"], grid[i], np.broadcast_to(ways, (len(i), rays, 3)))
        for x in range(6):
            w = np.maximum(ways @ AXES[x], 0)
            e[i, x] += (r * w[None, :, None]).sum(1) / w.sum()
    return dict(at=a + GAP * 0.5, n=n, light=e, solid=solid)


# --- files --------------------------------------------------------------------------------------------------------------

def pack(L):
    """All faces in one picture. Each face keeps its four strongest groups; the picture stores the square root of the share of
    the brightest value, because eyes see steps in the dark."""
    faces, whole = L["faces"], L["whole"]
    order = sorted(range(len(faces)), key=lambda i: (-whole[i].shape[0], -whole[i].shape[1]))
    area = sum((e.shape[0] + 2) * (e.shape[1] + 2) for e in whole)
    wide = 128
    while wide * wide < area * 1.1 and wide < 4096:
        wide *= 2
    x = y = row = 0
    place = {}
    for i in order:
        h, w = whole[i].shape[0] + 2, whole[i].shape[1] + 2
        if x + w > wide:
            x, y, row = 0, y + row, 0
        place[i] = (x + 1, y + 1)
        x += w
        row = max(row, h)
    high = 4 * ((y + row + 3) // 4)
    most = max(float(np.percentile(np.concatenate([e.max(2).ravel() for e in whole]), 99.9)), 1e-6)
    pic = np.zeros((high, wide, GROUPS))
    ids = []
    for i, e in enumerate(whole):
        strong = np.argsort(-e.sum((0, 1)), kind="stable")[:GROUPS]
        strong = [int(g) for g in strong if e[..., g].max() > most * 2e-5]
        ids.append(strong + [255] * (GROUPS - len(strong)))
        px, py = place[i]
        for c, g in enumerate(strong):
            pic[py - 1:py + e.shape[0] + 1, px - 1:px + e.shape[1] + 1, c] = np.pad(e[..., g], 1, "edge")
    return np.rint(np.sqrt(np.clip(pic / most, 0, 1)) * 255).astype(np.uint8), place, ids, most


def write(place, L, folder, rays_points=128, top=None):
    from PIL import Image
    folder = pathlib.Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    pic, where, ids, most = pack(L)
    lines = edges(L)
    keys = sorted(lines)
    across = 8
    rows = max(1, -(-(len(keys) + 1) // across))
    fine = np.full((rows * FINE_N, across * SLOT), 128, np.uint8)             # 128 = 1. Slot 0 stays so: nothing stands there
    slot = {}
    for s, key in enumerate(keys, 1):
        e = lines[key]
        y, x = (s // across) * FINE_N, (s % across) * SLOT
        fine[y:y + FINE_N, x:x + SLOT] = np.rint(np.pad(e, ((0, 0), (0, SLOT - e.shape[1])), "edge") * 127.5)
        slot[key] = s
    out = []
    for i, f in enumerate(L["faces"]):
        nv, nu = L["whole"][i].shape[:2]
        out.append([f["block"], f["axis"], f["side"], *[round(float(f[k]), 4) for k in ("w", "u0", "u1", "v0", "v1")], *where[i], nu, nv, *ids[i], *[slot.get((i, s), 0) for s in range(4)]])
    pts = points(L, rays_points, top)
    strong = np.argsort(-pts["light"].sum(1), axis=1, kind="stable")[:, :GROUPS]
    count = min(GROUPS, strong.shape[1])
    data = np.zeros((len(strong), GROUPS * 7), np.uint8)                      # four groups, then six sides for each of them
    data[:, :GROUPS] = 255
    for c in range(count):
        e = np.take_along_axis(pts["light"], strong[:, None, c:c + 1], 2)[..., 0]
        data[:, c] = np.where(pts["solid"] | (e.max(1) <= 0), 255, strong[:, c])
        data[:, GROUPS + c * 6:GROUPS + c * 6 + 6] = np.rint(np.sqrt(np.clip(e / most, 0, 1)) * 255)
    name = place["id"]
    Image.fromarray(pic, "RGBA").save(folder / (name + ".light.webp"), lossless=True, exact=True)
    Image.fromarray(fine, "L").save(folder / (name + ".edges.png"), optimize=True)
    colour = {}
    for l in L["lamps"]:
        colour.setdefault(l["group"], l.get("kelvin", 2700))
    (folder / (name + ".light.json")).write_text(json.dumps(dict(
        id=name, most=round(most, 5), groups=[dict(name=g, kelvin=colour[g]) for g in L["groups"]],
        faces=out, points=dict(at=[round(float(v), 4) for v in pts["at"]], n=[int(v) for v in pts["n"]], gap=GAP,
                                data=base64.b64encode(zlib.compress(data.tobytes(), 9)).decode(), bytes=data.size)), separators=(",", ":")))
    return dict(faces=len(out), values=sum(e.shape[0] * e.shape[1] for e in L["whole"]), picture=pic.shape, strips=len(keys), points=int((~pts["solid"]).sum()))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("place")
    p.add_argument("--out", required=True)
    p.add_argument("--rays", type=int, default=64)
    a = p.parse_args()
    place = json.loads(pathlib.Path(a.place).read_text("utf-8"))
    t = time.time()
    L = light(place, a.rays, say=lambda s: print("  %5.1f s  %s" % (time.time() - t, s)))
    print("LIGHT %s: %s in %.1f s" % (place["id"], write(place, L, a.out), time.time() - t))


if __name__ == "__main__":
    sys.exit(main())
