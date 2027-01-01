#!/usr/bin/env python3
"""How people turn on the spot (chapter 72, M-4; sources in docs/kaalvansh/sources.md): which foot goes first, how long it is in the
air, how high, how far it turns, and where head, chest and hips are meanwhile.
     python -I tools/kv/moves/turns.py <dir with .bvh> 69_16 69_17 …"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gaits import read, soft, down


def yaw(r):
    return np.unwrap(np.arctan2(r[:, 0, 2], r[:, 2, 2]))


def main():
    steps = []
    for name in sys.argv[2:]:
        j, rate = read(os.path.join(sys.argv[1], name + ".bvh"))
        s = lambda v: soft(v[:, None], rate, 0.10)[:, 0]
        # feet by the line from ankle to toe, the rest by their own frames, all from how they stand at the start
        y = {k: s(yaw(j[n][0])) for k, n in (("hips", "Hips"), ("chest", "Spine1"), ("head", "Head"))}
        for e in ("Left", "Right"):
            d = j[e + "ToeBase"][1] - j[e + "Foot"][1]
            y[e] = s(np.unwrap(np.arctan2(d[:, 0], d[:, 2])))
        y = {k: np.degrees(v - np.median(v[:int(rate * 0.3)])) for k, v in y.items()}
        leg = np.median(j["Hips"][1][:, 1])
        w = np.gradient(y["hips"]) * rate
        on = np.abs(w) > 25
        e = np.flatnonzero(np.diff(np.concatenate([[False], on, [False]]).astype(int)))
        for a, b in zip(e[0::2], e[1::2]):
            turn = y["hips"][b - 1] - y["hips"][a]
            if abs(turn) < 30:
                continue
            sg = np.sign(turn)
            print("%s %.2f s: hips turn %.0f in %.2f s, fastest %.0f/s" % (name, a / rate, turn, (b - a) / rate, np.abs(w[a:b]).max()))
            a0, b0 = max(a - int(rate * 0.5), 0), min(b + int(rate * 0.5), len(w) - 1)
            for k in ("head", "chest", "hips"):                                       # when has each done a quarter, half
                v = (y[k][a0:b0] - y[k][a0]) * sg
                print("   %-6s quarter %.2f half %.2f" % (k, *(np.argmax(v > q * abs(turn)) / rate - 0.5 for q in (0.25, 0.5))))
            far = np.abs(y["head"] - y["hips"])[a0:b0].max(), np.abs(y["chest"] - y["hips"])[a0:b0].max()
            print("   head before hips at most %.0f, chest %.0f" % far)
            for foot, toe in (("Left", "LeftToeBase"), ("Right", "RightToeBase")):
                d = down(j, toe, rate)
                g = np.flatnonzero(np.diff(d.astype(int)))
                up = None
                for k in g:
                    if d[k]:
                        up = k
                    elif up is not None and a0 <= up <= b0:
                        h = (j[foot + "Foot"][1][up:k + 1, 1] - j[foot + "Foot"][1][up, 1]).max(), (j[toe][1][up:k + 1, 1] - j[toe][1][up, 1]).max()
                        t = (y[foot][k] - y[foot][up]) * sg
                        inner = (foot == "Left") == (sg > 0)
                        lag = (y["hips"][up] - y[foot][up]) * sg
                        ahead = (y[foot][k] - y["hips"][k]) * sg
                        go = np.linalg.norm((j[foot + "Foot"][1][k] - j[foot + "Foot"][1][up])[[0, 2]])
                        side = (j["Hips"][1][(up + k) // 2] - (j["LeftFoot"][1][(up + k) // 2] + j["RightFoot"][1][(up + k) // 2]) / 2)[[0, 2]]
                        print("   %s foot %s at %+.2f for %.2f s: turns %.0f, behind the hips %.0f, lands %.0f ahead, ankle up %.3f toe %.3f m, %.2f m along" % ("inner" if inner else "outer", foot, (up - a) / rate, (k - up) / rate, t, lag, ahead, *h, go))
                        steps.append((inner, (k - up) / rate, t, lag, ahead, *h, go))
    a = np.array(steps, float)
    for i, n in ((1, "inner"), (0, "outer")):
        q = a[(a[:, 0] == i) & (a[:, 2] > 12)]
        print(n, len(q), "air %.2f turns %.0f behind %.0f ahead %.0f ankle %.3f toe %.3f along %.2f" % tuple(np.median(q[:, 1:], 0)))


main()
