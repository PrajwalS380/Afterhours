"""What the five pieces of clothing for the Gold Chest share (K-54): the stuff they're made of, somebody to try them on, and the quick look.
Each piece is a file of its own beside this one; bake.py, kv_set_pack.tscn and KvSet treat them as sets of one piece."""
import json
import sys

import numpy as np
from scipy.ndimage import label

from rainkeeper import who

GLASS, COPPER, BRASS, RUBBER, ROPE, CORK, TIN, WOOD, FELT, TUBE = 2, 4, 5, 6, 7, 8, 9, 10, 11, 12
COLOURS = {0: (196, 200, 208), 2: (110, 170, 185), 4: (178, 104, 70), 5: (190, 152, 78), 6: (44, 44, 48), 7: (150, 126, 88), 8: (150, 104, 66), 9: (150, 156, 160), 10: (112, 78, 52), 11: (120, 30, 36), 12: (128, 52, 38)}


def maker(parts, kinds, how, thin=(), single=(), apart=None):
    """apart: {part: where it stands while it's baked}, for parts that are laid down by the game (tell it as "stood").
    how: {names: function(cell, rng) → one clay for each name}. thin: skins laid on the body, which leave crumbs far away from it."""
    def make(cell, only=None, whole=True):
        out = {}
        for k, (names, f) in enumerate(how.items()):
            if only is None or any(n.split("_")[0] in only for n in names):
                got = f(cell, np.random.default_rng(540 + k))
                out.update(zip(names, got if isinstance(got, (tuple, list)) else [got]))
        for n in thin:
            if n in out:
                mark, _ = label(out[n].d < 0)
                sizes = np.bincount(mark.ravel())
                sizes[0] = 0
                out[n].d[(mark != sizes.argmax()) & (mark > 0)] = cell
        for n, c in out.items():
            if whole and apart and n.split("_")[0] in apart:                  # else the one hides in the other while baking
                c.lo = c.lo + np.round(np.array(apart[n.split("_")[0]]) / c.cell) * c.cell
            c.single = whole and (c.lo[0] > 0 or n.split("_")[0] in single)
        return [(n, kinds[n], out[n].mirror(0.0) if whole and not out[n].single else out[n]) for n in parts if n in out]
    return make


def walk(turn, down, off=.016, start=.070):
    """Down over the shirt from the neck, `down` metres in this direction (0 = in front). Gives (place, which way is down there, out)."""
    w = who()
    p = w.at([np.array([0, 1.478, .012]) + np.array([np.sin(turn), 0, np.cos(turn)]) * start], off)[0]
    way, gone = np.array([np.sin(turn), -.25, np.cos(turn)]), 0.0
    for _ in range(300):
        n = w.slope(p)[0]
        t = way - n * np.dot(way, n)
        t /= np.linalg.norm(t)
        if gone >= down - .0005:
            break
        q = w.at([p + t * min(.004, down - gone)], off)[0]
        gone += np.linalg.norm(q - p)
        p, way = q, t * .85 + np.array([0, -1.0, 0]) * .15
    n = w.slope(p, .02)[0]
    t = way - n * np.dot(way, n)
    return p, t / np.linalg.norm(t), n


def seat(p, down, out, size=1.0, tilt=0.0):
    """One row for KvSet: the place, its lower end's way, out, how big, how far off the shirt. tilt: its lower end stands off, radians."""
    w = who()
    shirt = w.v["cloth"]
    d, u = down * np.cos(tilt) + out * np.sin(tilt), out * np.cos(tilt) - down * np.sin(tilt)
    d = d - u * np.dot(d, u)
    d /= np.linalg.norm(d)
    near = shirt[np.argmin(((shirt - p) ** 2).sum(1))]
    return [*np.round(p, 4).tolist(), *np.round(d, 3).tolist(), *np.round(u, 3).tolist(), size, round(float((p - near) @ u), 5)]


def lying(rows):
    """For the quick look: what KvSet._lies does. Gives [(turn, place, size)]."""
    out = []
    for r in rows:
        up, tall = np.array(r[6:9]), -np.array(r[3:6])
        out.append((np.stack([np.cross(tall, up), tall, up], 1), np.array(r[:3]), r[9]))
    return out


def top(p):
    """The point of the shirt a shoulder piece hangs on, and which way is out there."""
    w = who()
    shirt = w.v["cloth"]
    q = shirt[np.argmin(((shirt - np.array(p)) ** 2).sum(1))]
    return [*q.tolist(), *w.slope(q)[0].tolist()]


def ring(a, b):
    """As KvSet._ring."""
    w = who()
    shirt = w.v["cloth"]
    a, b = w.bones[a], w.bones[b]
    n = np.linalg.norm(b - a)
    d = (b - a) / n
    t = (shirt - a) @ d
    way = shirt - a - t[:, None] * d
    way = way[(t > .45 * n) & (t < .95 * n) & (np.linalg.norm(way, axis=1) < .13)]
    mid = (way.min(0) + way.max(0)) / 2
    mid -= d * (mid @ d)
    far = np.sort(np.linalg.norm(way - mid, axis=1))
    return [*mid.round(5).tolist(), float(far[int(len(far) * .95)])]


def deep(name, p):
    return np.full(len(p), .012 if name.endswith("_g") else 0.0)


def moves(name, p):
    return np.zeros(len(p)), 0


def fit(**more):
    """What the game needs to put it on somebody else (KvSet)."""
    w = who()
    return {"bones": {k: v.round(5).tolist() for k, v in w.bones.items()}, "head": w.head, "seats": {}, "depth": depth(), **more}


def depth():
    """How far chest and back reach from the neck at four heights. As KvSet._deeper."""
    w = who()
    v, n, out = w.v["cloth"], w.bones["neck01"], []
    for h in range(4):
        z = v[(np.abs(v[:, 0]) < .12) & (np.abs(n[1] - v[:, 1] - (.05 + .04 * h)) < .02), 2] - n[2]
        out.append([round(float(z.max()), 5), round(float(z.min()), 5)])
    return out


def main(make, more=dict, see=None):
    from PIL import Image
    from wearer import picture
    a = sys.argv
    get = lambda k, d: a[a.index(k) + 1] if k in a else d
    if "--tell" in a:
        json.dump(fit(ring={"bracer": ring("lowerarm01_L", "wrist_L"), "shin": ring("lowerleg01_L", "foot_L")}, **more()), open(get("--tell", ""), "w"))
        return
    only = get("--only", "").split(",") if "--only" in a else None
    parts = []
    seats = more().get("seats", {})
    for n, k, c in make(float(get("--cell", "2")) / 1000, only, False):
        v, t = (np.asarray(x) for x in c.mesh())
        if n.split("_")[0] in seats:                                         # laid down many times
            for turn, at, size in lying(seats[n.split("_")[0]]):
                q = v @ turn.T * size + at
                parts += [(q, t, COLOURS[k]), (q * [-1, 1, 1], t[:, ::-1], COLOURS[k])]
            continue
        parts.append((v, t, COLOURS[k]))
        if c.lo[0] > 0:
            parts.append((v * [-1, 1, 1], t[:, ::-1], COLOURS[k]))
    if see and not only:
        see(parts)
    views = [tuple(float(x) for x in v.split(",")) for v in get("--views", "25,5;160,8").split(";")]
    size = tuple(int(x) for x in get("--size", "600x700").split("x"))
    Image.fromarray(picture(parts, views, size, tuple(float(x) for x in get("--mid", "0,1.55,0.03").split(",")), float(get("--tall", "0.75")), who())).save(get("--look", "look.png"))
