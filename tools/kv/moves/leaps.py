#!/usr/bin/env python3
"""Recorded leaps → game/kv/people/moves/leaps.json, read by KvLeap (chapter 72, M-5; sources in docs/kaalvansh/sources.md).
     python -I tools/kv/moves/leaps.py <dir with .bvh>
   Each is cut in two: 12 moments in the air, from the last touch to the first one, and 12 in the 0.55 s after it. All as seen from
   the hips, in the frame in which the person looks forward: +z ahead, +x to their left. The right leg is always the one that pushes."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import gaits
from make import vec

LEAPS = {"run": ["127_25", "127_26", "127_27", "127_28"],             # over something low, on both feet, and on
         "up": ["16_03", "16_04", "13_41", "13_42"]}                  # from standing, on the spot
K, AFTER = 12, 0.55
SWAP = {"armL": "armR", "foreL": "foreR", "footL": "footR", "toeL": "toeR"}
SWAP |= {v: k for k, v in SWAP.items()}


def one(path, kind):
    j, rate = gaits.read(path)
    leg = np.median(np.linalg.norm(j["LeftUpLeg"][1] - j["LeftLeg"][1], axis=1) + np.linalg.norm(j["LeftLeg"][1] - j["LeftFoot"][1], axis=1))
    root = (j["LeftUpLeg"][1] + j["RightUpLeg"][1]) / 2
    low = np.stack([np.minimum(j[s + "Foot"][1][:, 1] - 0.03, j[s + "ToeBase"][1][:, 1]) for s in ("Left", "Right")], 1)
    up = low.min(1) > np.percentile(low, 8) + 0.045
    e = np.flatnonzero(np.diff(np.concatenate([[0], up.astype(int), [0]])))
    a, b = max(((a, b) for a, b in zip(e[::2], e[1::2]) if a > 20), key=lambda q: q[1] - q[0])
    a, b = a - int(0.02 * rate), b + int(0.02 * rate)
    across = j["LeftUpLeg"][1] - j["RightUpLeg"][1] + 0.6 * (j["LeftArm"][1] - j["RightArm"][1])
    face = gaits.soft(np.stack([-across[:, 2], np.zeros(len(across)), across[:, 0]], 1), rate, 0.9)[(a + b) // 2]
    y = -np.arctan2(face[0], face[2]); c, s = np.cos(y), np.sin(y)
    to = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    before = slice(max(a - int(0.95 * rate), 0), max(a - int(0.15 * rate), 1)) if kind == "run" else slice(0, 15)
    at = np.concatenate([np.linspace(a, b, K), np.linspace(b, min(b + AFTER * rate, len(root) - 1), K + 1)[1:]])
    pick = lambda v: np.stack([np.interp(at, np.arange(len(v)), f) for f in v.reshape(len(v), -1).T], 1).reshape((len(at),) + v.shape[1:])
    out = {}
    for part, name in (("Hips", "hips"), ("Spine1", "chest"), ("Head", "head")):
        m = to @ j[part][0]
        u, _, w = np.linalg.svd(m[before].mean(0)); mid = u @ w
        out[name] = pick(vec(m @ mid.T))
    for e, side in (("L", "Left"), ("R", "Right")):
        chest = np.transpose(j["Spine1"][0], (0, 2, 1))
        for n, p, q in (("arm", "Arm", "ForeArm"), ("fore", "ForeArm", "Hand")):
            v = np.einsum("nij,nj->ni", chest, j[side + q][1] - j[side + p][1])
            out[n + e] = pick(v / np.linalg.norm(v, axis=1, keepdims=True))
        foot, toe = j[side + "Foot"][1], j[side + "ToeBase"][1]
        out["foot" + e] = pick((foot - root) @ to.T / leg)
        out["toe" + e] = pick((toe - foot) @ to.T / leg)
    stood = np.median(root[before][:, 1])
    out["dip"] = pick(np.stack([np.zeros(len(root)), (root[:, 1] - stood) / leg, np.zeros(len(root))], 1))
    pushes_left = out["footL"][0][1] < out["footR"][0][1] if kind == "run" else False
    if pushes_left:
        out = {SWAP.get(n, n): v * (np.array([1, -1, -1]) if n in ("hips", "chest", "head") else np.array([-1, 1, 1])) for n, v in out.items()}
    return out, (b - a) / rate


if __name__ == "__main__":
    book = {}
    for kind, files in LEAPS.items():
        took = [one(os.path.join(sys.argv[1], f + ".bvh"), kind) for f in files]
        t = {n: np.mean([q[0][n] for q in took], 0) for n in took[0][0]}
        if kind == "up":                                                 # both sides alike: whoever it is pushes with both
            t = {n: (v + (t[SWAP.get(n, n)] * (np.array([1, -1, -1]) if n in ("hips", "chest", "head") else np.array([-1, 1, 1])))) / 2 for n, v in t.items()}
        for n in ("armL", "armR", "foreL", "foreR"):
            t[n] /= np.linalg.norm(t[n], axis=1, keepdims=True)
        book[kind] = {n: np.round(v, 4).flatten().tolist() for n, v in t.items()}
        print("%-4s %.2f s in the air, chest %s, feet up %.2f of a leg, dip %.2f" % (kind, np.mean([q[1] for q in took]), np.degrees(t["chest"][[0, 5, 11, 15], 0]).round(), t["footL"][:K, 1].max() + 1, t["dip"][K:, 1].min()))
    json.dump({"about": "Made by tools/kv/moves/leaps.py from recordings of real people: docs/kaalvansh/sources.md", "air": K, "after_s": AFTER, "leaps": book},
              open("game/kv/people/moves/leaps.json", "w"), separators=(",", ":"))
