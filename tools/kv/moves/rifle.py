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


# Where the hips point, degrees, + to the left. Who recorded these stood side-on to shoot: the hips 40 degrees to the right while
# going straight ahead, both feet on one line. From behind that is a man with crossed legs (owner, 1 January, D-2000). So hips,
# knees and feet point where one goes, backwards away from it, and only the chest turns for the rifle.
HIPS = {"forward": -6, "forward left": 20, "left": 52, "backward left": -42, "backward": -8, "backward right": 36, "right": -52, "forward right": -28}
WIDE = {"walk": 0.085, "run": 0.070}      # legs: each foot so far beside the line one goes on
OUT = 6                                   # degrees the toes point outwards
INSTEAD = {"left": "forward left"}        # nobody steps left with the hips to the right


def yaw_of(v):
    return np.unwrap(np.arctan2(v[:, 0], v[:, 2]))


def turned(v, a):
    c, s = np.cos(a), np.sin(a)
    return np.stack([c * v[:, 0] + s * v[:, 2], v[:, 1], -s * v[:, 0] + c * v[:, 2]], 1)


def mean_way(a):
    return np.arctan2(np.sin(a).mean(), np.cos(a).mean())


def straighten(j, m, way, name, more):
    """Turns what is below the belt: `more` rad the whole way, then hips, knees and feet to where they belong."""
    kind, to = name.replace("crouching ", "").split(" ", 1)
    P = {k: v[1].copy() for k, v in j.items()}; n = len(P["Hips"]); t = np.arange(n)[:, None] / m
    line = way * t
    mid = (P["LeftUpLeg"] + P["RightUpLeg"]) / 2; l1, l2 = np.linalg.norm(P["LeftUpLeg"] - P["LeftLeg"], axis=1).mean(), np.linalg.norm(P["LeftLeg"] - P["LeftFoot"], axis=1).mean()
    centre = (mid - line).mean(0) * [1, 0, 1]
    new = turned(way[None], np.full(1, more))[0]; u = new / np.linalg.norm(new); left = np.array([u[2], 0, -u[0]])
    upper = {k: v - line for k, v in P.items()}
    low = lambda v: turned(v - line - centre, np.full(n, more)) + centre           # … in the frame that goes with them
    joints_ = {k: low(P[k]) for s in ("Left", "Right") for k in (s + "UpLeg", s + "Leg", s + "Foot", s + "ToeBase")}
    hips_mid = (joints_["LeftUpLeg"] + joints_["RightUpLeg"]) / 2
    across = joints_["LeftUpLeg"] - joints_["RightUpLeg"]; pel = np.unwrap(np.arctan2(-across[:, 2], across[:, 0]))
    want = np.radians(HIPS[to]); add = np.angle(np.exp(1j * (want - mean_way(pel))))
    pel = pel + add
    R = {k: v[0] for k, v in j.items()}
    R["Hips"] = library.turn(np.full(n, more + add)) @ R["Hips"]
    for bone, k_ in (("Spine1", 0.85 if to in ("forward", "backward") else 0.4), ("Hips", 0.9)):      # bent ahead, and not over to where the hips had pointed
        q = np.arcsin(np.clip(R[bone][:, 0, 1].mean() * k_, -0.5, 0.5)); c, s_ = np.cos(q), np.sin(q)
        R[bone] = np.array([[c, -s_, 0], [s_, c, 0], [0, 0, 1]]) @ R[bone]
    wide = (WIDE[kind] + (0.03 if "crouching" in name else 0.0)) * (l1 + l2)
    ahead_ = np.cos(want - np.arctan2(u[0], u[2]))                                 # below 0: backwards, the left foot is on the line's right. Sidewards the feet are on it
    for s, side in (("Left", 1), ("Right", -1)):
        hip = hips_mid + turned(joints_[s + "UpLeg"] - hips_mid, np.full(n, add))
        foot, toe = joints_[s + "Foot"], joints_[s + "ToeBase"]
        on = toe[:, 1] < np.percentile(toe[:, 1], 30)
        beside = (toe - hips_mid) @ left
        move = (side * wide * ahead_ + beside[on].mean() * (1 - abs(ahead_)) * 0.5 - beside[on].mean()) - 0.5 * (beside - beside[on].mean())
        foot, toe = foot + move[:, None] * left, toe + move[:, None] * left
        f = toe - foot; fy = yaw_of(f); flat = on & (np.abs(f[:, 1]) < 0.8 * np.linalg.norm(f, axis=1)); flat = flat if flat.any() else on
        m_ = mean_way(fy[flat]); goal = want + side * np.radians(OUT)
        off = np.angle(np.exp(1j * (fy - m_)))
        foot = toe - turned(f, goal + 0.6 * off - fy)
        d = foot - hip; far = np.linalg.norm(d, axis=1, keepdims=True); lim = 0.995 * (l1 + l2)
        foot = hip + d * np.minimum(1, lim / far); toe = toe + (foot - hip - d); d = foot - hip; far = np.minimum(far, lim)
        a = (l1 ** 2 - l2 ** 2 + far ** 2) / (2 * far); pole = np.stack([np.sin(pel), 0 * pel, np.cos(pel)], 1); e = d / far
        pole = pole - (pole * e).sum(1, keepdims=True) * e; pole /= np.linalg.norm(pole, axis=1, keepdims=True)
        joints_[s + "UpLeg"], joints_[s + "Foot"], joints_[s + "ToeBase"] = hip, foot, toe
        joints_[s + "Leg"] = hip + e * a + pole * np.sqrt(np.maximum(l1 ** 2 - a ** 2, 0))
    upper.update(joints_)
    return {k: (R[k], upper[k] + new * t) for k in P}, new


def long(z, n):
    j = {}
    get = lambda a, k: z["%s|%s|%s" % (n, a, k)]
    hips = get("P", "Hips"); m = len(hips) - 1; way = (hips[-1] - hips[0]) * [1, 0, 1]
    for k in {q.split("|")[2] for q in z.files if q.count("|") == 2}:
        P = np.concatenate([get("P", k)[:m] + way * i for i in range(TIMES)]); R = np.tile(get("R", k)[:m], (TIMES, 1, 1))
        j[k] = (R, P)
    return j, m, way


# Sprinting, whoever recorded these let the rifle swing from straight ahead to over the left arm, its end down: from behind it stuck out
# at the right, or a hand hung in the air (owner, 1 January, D-2008). It lies across the chest now, in both hands, its end up before the
# left shoulder, and a fifth of the swing stays, so that it lives with the steps.
ACROSS = (38.0, 24.0)                     # degrees to the left, and up
LIES = np.array([-0.155, -0.30, 0.27])    # the right palm, in legs
STAYS = 0.2


def across(gun, a, m):
    palm, way = gun[:, :3], gun[:, 3:]
    yaw, up = np.unwrap(np.arctan2(way[:, 0], way[:, 2])), np.arcsin(np.clip(way[:, 1], -1, 1))
    yaw = np.radians(ACROSS[0]) + STAYS * (yaw - yaw[a:a + m].mean()); up = np.radians(ACROSS[1]) + STAYS * (up - up[a:a + m].mean())
    return np.concatenate([LIES + STAYS * (palm - palm[a:a + m].mean(0)), np.stack([np.cos(up) * np.sin(yaw), np.sin(up), np.cos(up) * np.cos(yaw)], 1)], 1)


# They had the cheek at the sights the whole way: walking, the back was 23 degrees ahead and up to 14 to the right. With the gun carried
# nobody goes like that (D-2008). The back's middle is set upright, what moves with each step stays. Degrees ahead, [hips, chest].
LEANS = {"walk": (3, 6), "run": (6, 12), "sprint": (9, 20), "crouching": (18, 30)}
ROLLS = 0.5


def stands(r, kind, back):
    for k, a in zip(("hips", "chest"), LEANS[kind]):
        a = np.radians(a * (0.3 if back else 1.0))
        u = r[k][:, :, 1].mean(0); u /= np.linalg.norm(u); to = np.array([0, np.cos(a), np.sin(a)])
        v, c = np.cross(u, to), u @ to; x = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
        r[k] = (np.eye(3) + x + x @ x / (1 + c)) @ r[k]
        side = np.arctan2(r[k][:, 0, 1], r[k][:, 1, 1]) * ROLLS; c, s, o = np.cos(side), np.sin(side), 0 * side      # half of what the shoulders roll
        r[k] = np.stack([c, -s, o, s, c, o, o, o, o + 1], 1).reshape(-1, 3, 3) @ r[k]


def one(z, n):
    kind, to = n.replace("crouching ", "").split(" ", 1)
    from_ = n[:-len(to)] + INSTEAD.get(to, to)
    j, m, way = long(z, from_)
    if kind != "sprint":                                       # sprinting they look where they go already
        j, way = straighten(j, m, way, n, np.pi / 4 if from_ != n else 0.0)
    library.READ[n] = (j, 30.0)
    r, leg = library.clip(n, None, exact=True, way=way / m * 30)
    stands(r, "crouching" if "crouching" in n else kind, "backward" in to)
    at = lambda k: j[k][1]
    hand, other = (at(s + "Hand") + 0.7 * (at(s + "Palm") - at(s + "Hand")) for s in ("Right", "Left"))
    chest = (at("LeftArm") + at("RightArm")) / 2
    barrel = other - hand; barrel /= np.linalg.norm(barrel, axis=1, keepdims=True)
    gun = np.concatenate([(hand - chest) / leg, barrel], 1)
    if kind == "sprint":
        gun = across(gun, m * (TIMES // 2), m)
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
