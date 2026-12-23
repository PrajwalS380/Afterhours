#!/usr/bin/env python3
"""Checks the stored light against a slow, exact calculation (K-02): every point asks 256 spots of each lamp and follows
thousands of paths over eight bounces. The stored light must be less than 8% wrong on average.

    python3 tools/kv/light/exact.py [--points 240] [--paths 3000]
"""
import sys
import time

import numpy as np

import calc
from places import room


def exact(L, at, n, paths, seed=1, bounces=8):
    """Light at points, summed over all lamps. Its own way of working: chance, no stored values."""
    lo, hi, back = L["lo"], L["hi"], L["back"]
    dice = np.random.default_rng(seed)
    total = calc.direct(lo, hi, L["lamps"], L["groups"], at, n, 256).sum(1)
    p = np.repeat(at, paths, 0)
    m = np.repeat(n, paths, 0)
    who = np.repeat(np.arange(len(at)), paths)
    left = np.ones(len(p))
    more = np.zeros(len(at))
    for _ in range(bounces):
        way = dice.normal(size=p.shape)
        way /= np.linalg.norm(way, axis=1)[:, None]
        way = m + way * 0.99999                          # even over the half ball, weighted by the cosine
        way /= np.linalg.norm(way, axis=1)[:, None]
        d, k = calc.hit(lo, hi, p, way, 1e9)
        ok = k >= 0
        p, way, d, k, who, left = p[ok], way[ok], d[ok], k[ok], who[ok], left[ok]
        if not len(p):
            break
        end = p + way * d[:, None]
        gap = np.concatenate([np.where(way > 0, np.abs(end - lo[k]), np.inf), np.where(way < 0, np.abs(end - hi[k]), np.inf)], 1)
        a = gap.argmin(1)
        m = np.zeros_like(p)
        m[np.arange(len(p)), a % 3] = np.where(a < 3, -1, 1)
        p = end + m * calc.EPS * 2
        left = left * back[k]
        e = one_spot(L, p, m, dice)
        np.add.at(more, who, left * e)
    return total + more / paths


def one_spot(L, p, n, dice):
    """Direct light at many points, each asking one random spot on every lamp."""
    out = np.zeros(len(p))
    for l in L["lamps"]:
        v = dice.normal(size=p.shape)
        q = np.array(l["at"]) + v / np.linalg.norm(v, axis=1)[:, None] * l.get("size", 0.04)
        way = q - p
        d2 = (way ** 2).sum(1)
        d = np.sqrt(d2)
        r = calc.reach_of(l)
        cos = (way * n).sum(1) / d
        lit = np.nonzero((cos > 0) & (d < r))[0]
        ok = lit[calc.free(L["lo"], L["hi"], p[lit], q[lit])]
        out[ok] += calc.candela(l) * cos[ok] / d2[ok] * (1 - (d[ok] / r) ** 4) ** 2
    return out


def read(L, lines, i, u, v):
    """What the phone sees: the stored 20 cm softly joined, and the fine line on top. u, v in metres from the face's corner."""
    f = L["faces"][i]
    e = L["whole"][i].sum(2)
    nv, nu = e.shape
    w, h = f["u1"] - f["u0"], f["v1"] - f["v0"]
    one = lambda a, x, y: float(calc.soft(a, np.array([x]), np.array([y]))[0])
    value = one(e, u / w * nu - 0.5, v / h * nv - 0.5)
    # of the two sides along u only the nearer one counts, and so along v
    line = 1.0
    for sides in (((0, u, v, h), (1, w - u, v, h)), ((2, v, u, w), (3, h - v, u, w))):
        side, d, along, long = min(sides, key=lambda q: q[1])
        s = lines.get((i, side))
        if s is not None and d < calc.FINE * calc.FINE_N:
            line = min(line, one(s, along / long * s.shape[1] - 0.5, d / calc.FINE - 0.5)) if line <= 1 else one(s, along / long * s.shape[1] - 0.5, d / calc.FINE - 0.5)
    return value, value * line


def compare(count=240, paths=3000, seed=4):
    L = calc.light(room())
    lines = calc.edges(L)
    dice = np.random.default_rng(seed)
    inside = [i for i, f in enumerate(L["faces"]) if L["whole"][i].sum(2).mean() > 0.2]        # nobody sees the outside of the room
    size = np.array([(L["faces"][i]["u1"] - L["faces"][i]["u0"]) * (L["faces"][i]["v1"] - L["faces"][i]["v0"]) for i in inside])
    at, n, stored, plain, near = [], [], [], [], []
    for i in dice.choice(inside, count, p=size / size.sum()):
        f = L["faces"][i]
        u, v = dice.random() * (f["u1"] - f["u0"]), dice.random() * (f["v1"] - f["v0"])
        p = np.zeros(3)
        p[f["u"]], p[f["v"]], p[f["axis"]] = f["u0"] + u, f["v0"] + v, f["w"] + (1 if f["side"] else -1) * calc.EPS * 2
        a, b = read(L, lines, i, u, v)
        at.append(p), n.append(calc.normal(f)), plain.append(a), stored.append(b)
        near.append(min([d for s, d in ((0, u), (1, f["u1"] - f["u0"] - u), (2, v), (3, f["v1"] - f["v0"] - v)) if (i, s) in lines] or [9]) < 0.25)
    e = exact(L, np.array(at), np.array(n), paths)
    return e, np.array(stored), np.array(plain), np.array(near)


def main():
    arg = lambda n, d: int(sys.argv[sys.argv.index(n) + 1]) if n in sys.argv else d
    t = time.time()
    e, stored, plain, near = compare(arg("--points", 240), arg("--paths", 3000))
    wrong = lambda a, k=slice(None): 100 * np.abs(a[k] - e[k]).sum() / e[k].sum()
    each = lambda a, k=slice(None): 100 * np.mean(np.abs(a[k] - e[k]) / np.maximum(e[k], 0.05 * e.mean()))
    print("EXACT: %d points, %.0f s. Exact mean %.2f lux" % (len(e), time.time() - t, e.mean()))
    for name, a in (("with the fine line", stored), ("without it", plain)):
        print("  %-19s wrong by %.1f%% of all light, %.1f%% at a point (near inner edges %.1f%%, elsewhere %.1f%%)" % (name, wrong(a), each(a), each(a, near), each(a, ~near)))
    if "--where" in sys.argv:
        for k in np.argsort(-np.abs(stored - e))[:12]:
            print("    exact %.2f, stored %.2f, without line %.2f, near an edge: %s" % (e[k], stored[k], plain[k], near[k]))
        print("  on average %.1f%% too bright" % (100 * (stored.sum() / e.sum() - 1)))
    ok = each(stored) < 8
    print("EXACT CHECK %s: limit 8%% at a point" % ("PASS" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
