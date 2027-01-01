#!/usr/bin/env python3
"""Makes the machines (K-23): python3 tools/kv/machines/make.py --out <folder> [--only vesper_9,winch]. Then, for the game's files:
godot --headless --path . res://tests/tools/kv_machines_pack.tscn -- --in <folder>"""
import argparse
import json
import multiprocessing
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, "..", "things"))
from rig import GLASS, GLOW, WRITTEN, Rig                                                         # noqa: E402
from dark import corners_dark                                                                     # noqa: E402
import tram                                                                                       # noqa: E402
import wheels                                                                                     # noqa: E402
import arms                                                                                       # noqa: E402
import chests                                                                                     # noqa: E402
import tales                                                                                      # noqa: E402
import hung                                                                                       # noqa: E402
import importlib.util                                                                             # noqa: E402

_s = importlib.util.spec_from_file_location("things_make", os.path.join(HERE, "..", "things", "make.py"))
things_make = importlib.util.module_from_spec(_s)
_s.loader.exec_module(things_make)

GRID = {"gun": 65536.0, "tale": 65536.0, "chest": 8192.0, "vehicle": 8192.0}
VEHICLE = {"near": (0.92, 0.7), "middle": (0.6, 0.38), "far": (0.2, 0.1)}                                  # from … at least: as fine as the budget allows
GUN = {"near": (1.0, 0.72), "middle": (0.72, 0.44), "far": (0.12, 0.08)}                             # near: before your own eye; middle: in a hand; far: from 15 m (chapter 65)
TALE = {"near": (1.0, 0.6), "middle": (0.6, 0.35)}                                                   # what a look of a trade brings; from 15 m on nobody sees it
ALLOWED = {"gun": {"near": 12000, "middle": 6000, "far": 1200}, "tale": {"near": 3000, "middle": 1200}, "chest": {"near": 11500, "middle": 6000},
           "bicycle": {"near": 13000, "middle": 5000, "far": 800}, "hand_cart": {"near": 10000, "middle": 4000, "far": 600},
           "tram_half": {"near": 9950, "middle": 7800, "far": 1140}, "tram_inside": {"near": 11000}, "tram_bogie": {"near": 5000, "middle": 1800, "far": 340},
           "tram_pole": {"near": 1500, "middle": 700, "far": 120}, "tram_way": {"near": 5000, "far": 1800}}     # chapter 50; a tram is two halves, two bogies, one pole: 60,000, 20,000, 3,000
# name: maker, kind, words, kilos, what it sounds like, does wet change it, its length in metres and along what
M = {
    "old_six_core": (arms.ARMS["old_six_core"], "gun", "", 1.05, "metal_sheet", False, (0.245, 2)),
    "old_six": (arms.ARMS["old_six"], "gun", "Old Six", 1.05, "metal_sheet", False, (0.245, 2)),
    "vesper_9": (arms.ARMS["vesper_9"], "gun", "Vesper 9", 0.88, "metal_sheet", False, (0.208, 2)),
    "bagula": (arms.ARMS["bagula"], "gun", "Bagula", 2.9, "metal_sheet", False, (0.65, 2)),
    "khatmal": (arms.ARMS["khatmal"], "gun", "Khatmal", 2.4, "metal_sheet", False, (0.46, 2)),
    "kestrel_core": (arms.ARMS["kestrel_core"], "gun", "", 3.3, "metal_sheet", False, (0.82, 2)),
    "kestrel": (arms.ARMS["kestrel"], "gun", "Kestrel", 3.3, "metal_sheet", False, (0.82, 2)),
    "shikra": (arms.ARMS["shikra"], "gun", "Shikra", 4.4, "metal_sheet", False, (0.925, 2)),
    "ridge_rifle": (arms.ARMS["ridge_rifle"], "gun", "Ridge Rifle", 4.0, "metal_sheet", False, (0.972, 2)),
    "longshot": (arms.ARMS["longshot"], "gun", "Longshot", 4.6, "metal_sheet", False, (1.026, 2)),
    "long_eye": (arms.ARMS["long_eye"], "gun", "Long Eye", 4.6, "metal_sheet", False, (0.972, 2)),
    "two_doors_core": (arms.ARMS["two_doors_core"], "gun", "", 2.6, "metal_sheet", False, (0.586, 2)),
    "shikra_core": (arms.ARMS["shikra_core"], "gun", "", 4.4, "metal_sheet", False, (0.935, 2)),
    "longshot_core": (arms.ARMS["longshot_core"], "gun", "", 4.6, "metal_sheet", False, (1.026, 2)),
    "ridge_core": (arms.ARMS["ridge_core"], "gun", "", 4.0, "metal_sheet", False, (0.972, 2)),
    "two_doors": (arms.ARMS["two_doors"], "gun", "Two Doors", 2.6, "metal_sheet", False, (0.586, 2)),
    "breaker_core": (arms.ARMS["breaker_core"], "gun", "", 3.4, "metal_sheet", False, (0.826, 2)),
    "breaker": (arms.ARMS["breaker"], "gun", "Breaker", 3.4, "metal_sheet", False, (0.826, 2)),
    "winch": (arms.ARMS["winch"], "gun", "Winch", 8.6, "metal_sheet", False, (0.986, 2)),
    "spring_bow": (arms.ARMS["spring_bow"], "gun", "Spring Bow", 1.9, "metal_sheet", False, (1.231, 1)),
    "lamplighter": (arms.ARMS["lamplighter"], "gun", "Lamplighter", 1.1, "metal_sheet", False, (0.28, 2)),
    "bicycle": (wheels.bicycle, "vehicle", "Bicycle", 17.0, "metal_sheet", False, (1.80, 2)),
    "tram_half": (tram.tram_half, "vehicle", "Tram, one half", 5600.0, "metal_sheet", False, (6.86, 2)),
    "tram_inside": (tram.tram_inside, "vehicle", "Tram, inside of one half", 900.0, "wood", False, (6.4, 2)),
    "tram_bogie": (tram.tram_bogie, "vehicle", "Tram, wheels", 1700.0, "metal_sheet", False, (2.2, 2)),
    "tram_pole": (tram.tram_pole, "vehicle", "Tram, pole", 100.0, "metal_sheet", False, (7.0, 2)),
    "tram_way": (tram.tram_way, "vehicle", "Rails, wire and gates", 4000.0, "metal_sheet", False, (68.0, 2)),
    "hand_cart": (wheels.hand_cart, "vehicle", "Hand cart", 85.0, "wood", True, (2.20, 2)),
}
M.update({n: (t, "tale", n, 0.1, "metal_sheet", False, (0, 2)) for n, t in tales.TALES.items()})
M.update({n: (t, "tale", n, 0.05, "metal_sheet", False, (0, 1)) for n, t in hung.HUNG.items()})
M.update({n: (t, "chest", n, 38.0, "wood", False, (1.16, 0)) for n, t in chests.CHESTS.items()})


def one(job):
    name, level, fine, out = job
    maker, kind, *_ = M[name]
    most = limit(name, level)
    fine, least = fine if isinstance(fine, tuple) else (fine, fine)
    while True:
        f = Rig(fine)
        f.gun = kind in ("gun", "tale", "chest")
        maker(f)
        if len(f.ix) // 3 <= most or fine <= least:
            break
        fine = max(least, fine - 0.04)
    if len(f.ix) // 3 > most:
        was = len(set(f.of))
        f.thin_to(most)
        if name in hung.HUNG:
            print("%s %s: %d of %d pieces left out" % (name, level, was - len(set(f.of)), was))
    dark = corners_dark(f, 20 if fine > 0.3 else 12, 0.014 if f.gun else 0.0)
    rows = np.zeros((len(f.vs), 22), np.float32)
    hand = touched(f) if kind == "gun" else np.zeros(len(f.vs))
    for i, (p, n, t, uv, c, rough, k_, pattern) in enumerate(f.vs):
        k = 1.0 if k_ in (GLASS, GLOW) else (0.82 + 0.18 * dark[i]) if k_ == WRITTEN else (0.62 + 0.38 * dark[i]) if f.gun else 0.3 + 0.7 * dark[i]
        rows[i] = (*p, *n, *t, *uv, *(x / 255 * k for x in c), rough, k_, pattern, dark[i], f.who[i], f.edges[i], hand[i], dark[i])
    rows[:, 0:3] = np.round(rows[:, 0:3] * GRID[kind]) / GRID[kind]                               # round numbers pack smaller
    rows[:, 9:11] = np.round(rows[:, 9:11] * 8192) / 8192
    ix = np.array(f.ix, np.int64)
    key = np.round(rows * np.array([2e5] * 3 + [90] * 3 + [30] * 3 + [2e4] * 2 + [255] * 4 + [1, 1, 0, 1] + [15, 31, 31])).astype(np.int64)
    _, first, new = np.unique(key, axis=0, return_index=True, return_inverse=True)                # corners that are the same are one
    order = np.argsort(first)
    rank = np.empty_like(order)
    rank[order] = np.arange(len(order))
    rows, ix = rows[first[order]], rank[new.reshape(-1)[ix]]
    rows.tofile(os.path.join(out, "%s_%s.corners" % (name, level)))
    ix.astype(np.int32).tofile(os.path.join(out, "%s_%s.triangles" % (name, level)))
    return name, level, len(f.ix) // 3, f if level == "near" else None


def touched(f):
    """How often a hand, a sling or a holster has been there: 0 … 1 for each corner."""
    at = np.array([v[0] for v in f.vs])
    spots = [(g[0], 0.052, 1.0) for g in f.grips] + [(q["at"], r, k) for n, r, k in (("muzzle", 0.030, 0.75), ("trigger", 0.020, 1.0), ("port", 0.034, 0.7), ("sight_back", 0.018, 0.5), ("sight_front", 0.018, 0.6), ("touch", 0.030, 0.9)) for q in f.marks.get(n, [])]
    out = np.zeros(len(at))
    for p, r, k in spots:
        d = np.linalg.norm(at - np.array(p), axis=1)
        out = np.maximum(out, k * np.exp(-(d / r) ** 2 * 0.7))
    return out


def entry(name, f, counts):
    _, kind, words, kilos, surface, wet, long = M[name]
    lo, hi = f.size()
    e = dict(words=words, kind=kind, kg=kilos, long=round(hi[long[1]] - lo[long[1]], 4), triangles=counts, parts=f.parts, marks=f.marks)
    for p in e["parts"]:
        p["at"], p["axis"] = [round(c, 5) for c in p["at"]], [round(c, 5) for c in p["axis"]]
    e["hands"] = {"mass": min(kilos, 60), "size": [round(h - l, 4) for l, h in zip(lo, hi)], "form": "pistol" if kind == "gun" else "two_flat", "surface": surface, "belongs": "nobody_yet",
                  "grips": [{"at": g[0], "along": g[1], "palm": g[2]} for g in f.grips], "takeable": kind == "gun", "wet": wet, "drop_db": float(things_make.drop(kilos, surface))}
    return e


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--out", required=True)
    a.add_argument("--only", default="")
    a = a.parse_args()
    os.makedirs(a.out, exist_ok=True)
    began = time.time()
    names = a.only.split(",") if a.only else list(M)
    jobs = [(n, l, q, a.out) for n in names for l, q in LEVELS(n).items()]
    with multiprocessing.Pool(max(1, (os.cpu_count() or 2) - 1)) as pool:
        done = pool.map(one, jobs, chunksize=1)
    told = {}
    for n in names:
        counts = {l: c for m, l, c, _ in done if m == n}
        told[n] = entry(n, next(f for m, _, _, f in done if m == n and f), counts)
        for l, c in counts.items():
            most = limit(n, l)
            print("%-14s %-7s %6d of %6d%s" % (n, l, c, most, "  TOO MANY" if c > most else ""))
        print("   %.3f m, size %s" % (told[n]["long"], told[n]["hands"]["size"]))
    with open(os.path.join(a.out, "machines.json"), "w") as f:
        json.dump(told, f, separators=(",", ":"))
    print("%.1f s" % (time.time() - began))


def limit(name, level):
    if name.endswith("_core") and level == "middle":
        return 3300                                                   # a sculpted look lies over it: 10,000 together
    if name in hung.HUNG:
        return hung.FACES.get(name, {"near": 1700, "middle": 620})[level]                      # 30 KB for both
    return ALLOWED[M[name][1] if M[name][1] in ALLOWED else name][level]


def LEVELS(name):
    return GUN if M[name][1] == "gun" else TALE if M[name][1] in ("tale", "chest") else {l: q for l, q in VEHICLE.items() if l in ALLOWED[name]}


if __name__ == "__main__":
    main()
