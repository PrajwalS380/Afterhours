#!/usr/bin/env python3
"""People with a rifle (out of rifle_read.py) → game/kv/people/moves/rifle.bin and crouch.bin: strides that go round for ever,
in eight directions, walking, running, sprinting and low (chapter 75; sources in docs/kaalvansh/sources.md).
     python -I tools/kv/moves/rifle.py <rifle.npz> [--list]
   As library.py writes them, with three differences: +z is where the person looks and not where the hips point, nothing is
   mirrored (the rifle stays on the right), and six numbers more: where the right palm is, seen from the middle between the
   shoulder joints, in legs, and
   where the barrel points."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import gaits, library

TIMES = 9                                 # so often one after the other, and the middle one is kept: nothing is cut at its ends
WAYS = ["forward", "forward left", "left", "backward left", "backward", "backward right", "right", "forward right"]
SETS = {"rifle": ["walk " + w for w in WAYS] + ["run " + w for w in WAYS] + ["sprint " + w for w in ("forward", "forward left", "forward right")],
        "crouch": ["walk crouching " + w for w in WAYS]}


def long(z, n):
    j = {}
    get = lambda a, k: z["%s|%s|%s" % (n, a, k)]
    hips = get("P", "Hips"); m = len(hips) - 1; way = (hips[-1] - hips[0]) * [1, 0, 1]
    for k in {q.split("|")[2] for q in z.files if q.count("|") == 2}:
        P = np.concatenate([get("P", k)[:m] + way * i for i in range(TIMES)]); R = np.tile(get("R", k)[:m], (TIMES, 1, 1))
        j[k] = (R, P)
    return j, m, way


def one(z, n):
    j, m, way = long(z, n)
    library.READ[n] = (j, 30.0)
    r, leg = library.clip(n, None, exact=True, way=way / m * 30)
    at = lambda k: j[k][1]
    hand, other = (at(s + "Hand") + 0.7 * (at(s + "Palm") - at(s + "Hand")) for s in ("Right", "Left"))
    chest = (at("LeftArm") + at("RightArm")) / 2
    barrel = other - hand; barrel /= np.linalg.norm(barrel, axis=1, keepdims=True)
    gun = np.concatenate([(hand - chest) / leg, barrel], 1)
    a = m * (TIMES // 2)
    rows = np.concatenate([library.row(r), np.zeros((len(r["yaw"]), 2)), gun[:len(r["yaw"])]], 1)
    look = library.ahead(r)
    return rows[a:a + m], look[a:a + m], leg


def main():
    z = np.load(sys.argv[1])
    for name, clips_ in SETS.items():
        rows, looks, clips = [], [], []
        for n in clips_:
            a, q, leg = one(z, n)
            clips.append((sum(len(x) for x in rows), len(a))); rows.append(a); looks.append(q)
            if "--list" in sys.argv:
                print("%-30s %2d  %+.2f %+.2f m/s  down %.2f %.2f  hips %.3f-%.3f  lift %.2f  roll %.2f..%.2f" % (n, len(a), a[:, 0].mean() * leg, a[:, 1].mean() * leg, a[:, 30].mean(), a[:, 36].mean(), a[:, 4].min(), a[:, 4].max(), a[:, [33, 39]].max(), a[:, [34, 40]].min(), a[:, [34, 40]].max()), file=sys.stderr)
        library.write("game/kv/people/moves/%s.bin" % name, rows, looks, clips, 0, len(clips_))


if __name__ == "__main__":
    main()
