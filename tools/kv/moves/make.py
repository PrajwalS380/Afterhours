#!/usr/bin/env python3
"""Recorded steps → game/kv/people/moves/steps.json, read by KvGait.
     python -I tools/kv/moves/make.py <dir with .bvh>        (which recordings: GAITS below)"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import gaits

# name: recordings, [slowest, fastest] m/s, [way from, to] in degrees (0 ahead, 180 back)
GAITS = {
    "stroll": (["08_04", "16_34"], (0.9, 1.15), (-12, 12)),
    "walk": (["07_01", "35_01"], (1.2, 1.5), (-12, 12)),
    "jog": (["09_09", "35_20", "35_24"], (3.3, 3.7), (-12, 12)),
    "run": (["16_55"], (3.8, 4.4), (-12, 12)),
    "back": (["40_02", "41_05", "09_12"], (0.62, 1.2), (155, 205)),
}
ONE_SIDED = 0.6        # share of the person's own left-right difference that stays


def vec(m):
    """Rotation → axis times angle."""
    a = np.arccos(np.clip((np.trace(m, axis1=1, axis2=2) - 1) / 2, -1, 1))
    w = np.stack([m[:, 2, 1] - m[:, 1, 2], m[:, 0, 2] - m[:, 2, 0], m[:, 1, 0] - m[:, 0, 1]], 1)
    return w * np.where(a > 1e-5, a / np.maximum(2 * np.sin(a), 1e-9), 0.5)[:, None]


def one(q):
    c = q["cols"]
    out = {}
    for part, name in (("Hips", "hips"), ("Spine1", "chest"), ("Head", "head")):
        m = c[part].reshape(-1, 3, 3)
        u, _, w = np.linalg.svd(m); m = u @ w
        mid = m.mean(0); u, _, w = np.linalg.svd(mid); mid = u @ w
        out[name] = vec(m @ mid.T)                                       # only what moves: how somebody is built stays out
    for n in ("armL", "foreL", "armR", "foreR"):
        out[n] = c[n]
    out["sway"] = c["hips"] - c["hips"].mean(0)
    for n in out:                                                        # no jump where the step begins again
        v = out[n]; k = gaits.MOMENTS
        jump = v[0] - (v[-1] + (v[-1] - v[-2]))
        out[n] = v + jump * (np.arange(k) / k - 0.5)[:, None]
    return out


def mirror(t):
    half = gaits.MOMENTS // 2
    m = {}
    for n, v in t.items():
        w = np.roll(v, half, 0) * (np.array([1, -1, -1]) if n in ("hips", "chest", "head") else np.array([-1, 1, 1]))
        m[{"armL": "armR", "armR": "armL", "foreL": "foreR", "foreR": "foreL"}.get(n, n)] = w
    return m


def wave(v):
    """Only the first five waves of a step: a real one has no more, the rest is the camera's trembling."""
    f = np.fft.rfft(v, axis=0); f[6:] = 0
    return np.fft.irfft(f, len(v), axis=0)


def main():
    book = {}
    for name, (files, fast, way) in GAITS.items():
        took = [q for f in files for q in gaits.steps(os.path.join(sys.argv[1], f + ".bvh"))
                if fast[0] <= q["speed"] <= fast[1] and way[0] <= (q["way"] if way[1] < 180 else q["way"] % 360) <= way[1] and abs(q["right"] - 0.5) < 0.07 and q["gap"] < 0.45]
        assert took, name
        ts = [one(q) for q in took]
        t = {n: np.mean([x[n] for x in ts], 0) for n in ts[0]}
        m = mirror(t)
        t = {n: wave(t[n] * (0.5 + ONE_SIDED / 2) + m[n] * (0.5 - ONE_SIDED / 2)) for n in t}
        for n in ("armL", "armR", "foreL", "foreR"):
            t[n] /= np.linalg.norm(t[n], axis=1, keepdims=True)
        book[name] = {"speed": round(float(np.mean([q["speed"] for q in took])), 3), "stride": round(float(np.mean([q["speed"] * q["long"] / q["leg"] for q in took])), 3),
                      "down": round(float(np.mean([q["duty"] for q in took])), 3), **{n: np.round(v, 4).flatten().tolist() for n, v in t.items()}}
        print("%-7s %d steps, %.2f m/s, hips turn %.0f, chest turns %.0f, arm swings %.0f degrees" % (name, len(took), book[name]["speed"],
            *[np.degrees(np.ptp(t[n][:, 1])) for n in ("hips", "chest")], np.degrees(np.ptp(np.arctan2(t["armL"][:, 2], -t["armL"][:, 1])))))
    json.dump({"about": "Made by tools/kv/moves/make.py from recordings of real people: docs/kaalvansh/sources.md", "moments": gaits.MOMENTS, "steps": book},
              open("game/kv/people/moves/steps.json", "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
