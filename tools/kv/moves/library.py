#!/usr/bin/env python3
"""Whole movements of real people → game/kv/people/moves/library.bin, from which KvMotion picks the nearest moment
(D-1977, chapter 73; sources in docs/kaalvansh/sources.md).
     python -I tools/kv/moves/library.py <dir with .bvh> [--list]
   30 moments a second, each also mirrored. All in the frame of the one who moves: +z where the hips point, +x to their left,
   y up. Lengths are shares of the leg (hip to ankle), so they fit every body. What the feet do is said as KvSteps says it:
   the spot under the ankle when the sole is flat, how far the sole is above it, how far the foot is rolled and where it points."""
import os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import gaits

HZ = 30
AHEAD = (0.2, 0.4, 0.7)                  # s: where they will be
# recording: [from, to] in s, None = all of it
TAKE = {
    "walk": "35_01 35_02 16_11 16_13 16_17 16_18 16_19 16_20 16_21 16_22 16_31 16_32 16_33 16_34 69_01 69_20 69_24 69_28 69_31 143_32 143_38",
    "turn": {"69_12": (0, 16), "69_13": (0, 12), "104_27": (0, 20)},
    "run": "09_01 09_03 09_05 09_07 09_11 16_08 16_35 16_37 16_38 16_39 16_40 16_41 16_42 16_43 16_44 16_45 16_48 16_49 16_50 16_51 16_52 16_53 16_54 16_55 16_56 16_57 "
           "35_17 35_20 35_22 38_03 104_06 104_08 104_09 104_10 104_37 104_53 104_54 104_56 104_57 127_03 127_04 127_06 127_07 127_08 127_09 127_10 127_11 127_12 127_13 "
           "127_14 127_15 127_16 127_17 127_18 127_19 127_20 128_02 128_03 128_05 128_06 139_10 139_12 139_13 141_01 141_02 141_03 141_34 143_01 143_02 143_03 143_04 143_42",
    "side": {"143_39": None, "143_40": None, "141_31": None, "141_33": None, "69_34": (0, 14), "69_50": None, "69_42": (0, 10)},
}
FOOT = (0.065, 0.13, 0.085)              # m: heel behind, ball before, ankle above the sole, of a grown-up as in the recordings


def turn(a):
    c, s, o, l = np.cos(a), np.sin(a), np.zeros_like(a), np.ones_like(a)
    return np.stack([c, o, s, o, l, o, -s, o, c], -1).reshape(-1, 3, 3)


def quat(m):
    """Rotation → x y z w, never flipping its sign from one moment to the next."""
    q = np.empty((len(m), 4))
    for i, r in enumerate(m):
        k = np.array([[r[0, 0] - r[1, 1] - r[2, 2], 0, 0, 0], [r[0, 1] + r[1, 0], r[1, 1] - r[0, 0] - r[2, 2], 0, 0],
                      [r[0, 2] + r[2, 0], r[1, 2] + r[2, 1], r[2, 2] - r[0, 0] - r[1, 1], 0], [r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1], r[0, 0] + r[1, 1] + r[2, 2]]]) / 3
        w, v = np.linalg.eigh(k, UPLO="L")
        q[i] = v[:, 3]
        if q[i] @ (q[i - 1] if i else np.array([0, 0, 0, 1.0])) < 0:
            q[i] = -q[i]
    return q


def contact(toe, heel, rate):
    """The ball of the foot is down and hardly moves."""
    p = gaits.soft(toe, rate, 0.03); v = np.linalg.norm(np.gradient(p, axis=0) * rate, axis=1)
    fast = np.percentile(v, 97)
    floor = np.percentile(p[:, 1], 5)
    d = (p[:, 1] < floor + 0.05) & (v < max(0.35, min(0.19 * fast, 2.3)))
    h = gaits.soft(heel, rate, 0.03); w = np.linalg.norm(np.gradient(h, axis=0) * rate, axis=1)
    d |= (h[:, 1] < np.percentile(h[:, 1], 5) + 0.045) & (w < max(0.35, min(0.16 * np.percentile(w, 97), 1.6)))      # who walks lands on the heel first
    for want, n in ((False, 0.06), (True, 0.06)):                         # first close small holes, then drop what is shorter
        e = np.flatnonzero(np.diff(np.concatenate([[False], d == want, [False]]).astype(int)))
        for s, t in zip(e[0::2], e[1::2]):
            if (t - s) / rate < n and s > 0 and t < len(d):
                d[s:t] = not want
    return d, floor


READ = {}                                # each file is looked at twice


def joints(path):
    if path not in READ:
        READ[path] = gaits.read(path)
    return READ[path]


def knees(path):
    """How far both knees are bent, rad, as the marks say."""
    j, rate = joints(path); P = {n: gaits.soft(v[1], rate, 0.05) for n, v in j.items()}; out = []
    for e in ("Left", "Right"):
        a, b = P[e + "Leg"] - P[e + "UpLeg"], P[e + "Foot"] - P[e + "Leg"]
        out.append(np.arccos(np.clip((a * b).sum(1) / np.linalg.norm(a, axis=1) / np.linalg.norm(b, axis=1), -1, 1)))
    return out


STRAIGHT = {}                            # person → what the marks say when that leg is as straight as it gets: on some 13 degrees


def clip(path, part, exact=False, way=None):
    """`exact`: joints of a skeleton and not marks on the skin: what they say of the knee is right as it is.
       `way`: m/s, always the same, and the person looks along +z."""
    j, rate = joints(path)
    P = {n: gaits.soft(v[1], rate, 0.05) for n, v in j.items()}
    R = {n: v[0] for n, v in j.items()}
    leg = np.median(np.linalg.norm(P["LeftUpLeg"] - P["LeftLeg"], axis=1) + np.linalg.norm(P["LeftLeg"] - P["LeftFoot"], axis=1))
    size = leg / 0.84
    mid = (P["LeftUpLeg"] + P["RightUpLeg"]) / 2
    root = gaits.soft(mid, rate, 0.30)
    across = P["LeftUpLeg"] - P["RightUpLeg"] + 0.35 * (P["LeftArm"] - P["RightArm"])
    across = gaits.soft(across, rate, 0.30)
    yaw = np.unwrap(np.arctan2(-across[:, 2], across[:, 0]))
    if way is not None:
        yaw = np.zeros(len(mid)); at = np.arange(len(mid))[:, None] / rate; root = way * at + (mid - way * at).mean(0) * [1, 0, 1] + [0, 1, 0] * mid.mean(0)
    home = turn(-yaw)
    feet = []
    for e in ("Left", "Right"):
        on, floor = contact(P[e + "ToeBase"], P[e + "Foot"], rate)
        way = P[e + "ToeBase"] - P[e + "Foot"]
        flat = np.hypot(way[:, 0], way[:, 2]); pitch = -np.arctan2(way[:, 1], flat)
        still = on & (np.linalg.norm(np.gradient(P[e + "Foot"], axis=0) * rate, axis=1) < 0.25)
        zero = np.median(pitch[still]) if still.sum() > 5 else np.percentile(pitch[on], 25) if on.any() else np.median(pitch)
        feet.append([on, way, pitch, zero])
    zero = np.median([f[3] for f in feet])
    ground = np.median([np.percentile(P[e + "ToeBase"][:, 1], 5) for e in ("Left", "Right")])
    hl, bl, up = [v * size for v in FOOT]
    out = []
    for e, (on, way, pitch, z) in zip(("Left", "Right"), feet):
        z = 0.5 * z + 0.5 * zero
        roll = np.clip(gaits.soft((pitch - z)[:, None], rate, 0.05)[:, 0], -0.6, 1.5)
        yawf = np.unwrap(np.arctan2(way[:, 0], way[:, 2]))
        # straight down the shin the foot's own heading can't be read from above
        yawf = np.arctan2(way[:, 0], way[:, 2]); yawf = yaw + np.angle(np.exp(1j * (yawf - yaw)))
        steep = (np.abs(pitch) > 0.95) | (np.abs(yawf - yaw) > 1.2)
        if steep.any() and not steep.all():
            i = np.arange(len(yawf)); yawf[steep] = yaw[steep] + np.interp(i[steep], i[~steep], (yawf - yaw)[~steep])
        yawf = yaw + np.clip(gaits.soft((yawf - yaw)[:, None], rate, 0.06)[:, 0], -0.9, 0.9)
        long = np.median(np.linalg.norm(way, axis=1)); c = np.cos(z) * long     # from ankle to ball when flat, as measured
        f = np.stack([np.sin(yawf), np.zeros_like(yawf), np.cos(yawf)], 1)
        ball = P[e + "ToeBase"]
        high = np.maximum(ball[:, 1] - ground, 0)
        # over the ball it turns round the ball; on the heel round the heel
        spot = ball - f * c
        k = np.clip((0.15 - roll) / 0.30, 0, 1); k = (k * k * (3 - 2 * k))      # from one to the other softly
        ankle = P[e + "Foot"]
        flatness = ankle - (f * (-hl) + np.stack([f[:, 0] * (np.cos(roll) * hl + np.sin(roll) * up), np.cos(roll) * up - np.sin(roll) * hl, f[:, 2] * (np.cos(roll) * hl + np.sin(roll) * up)], 1))
        spot = spot + (flatness - spot) * k[:, None]
        # who rolls over the toes doesn't stand there any more: from then on the foot goes as it was recorded
        quick = 0.45 + 0.16 * np.linalg.norm(np.gradient(root, axis=0) * rate, axis=1)
        go = np.linalg.norm(np.gradient(gaits.soft(spot, rate, 0.04)[:, [0, 2]], axis=0) * rate, axis=1)
        e_ = np.flatnonzero(np.diff(np.concatenate([[False], on, [False]]).astype(int)))
        for a, b in zip(e_[0::2], e_[1::2]):
            while b < len(on) and b - a > 0.08 * rate and go[b - 1] > quick[b - 1] and roll[b - 1] > 0.3:
                b -= 1; on[b] = False
        # where the ankle of our foot is, seen from that spot: along the foot, and up
        r0, r1 = np.maximum(roll, 0), np.minimum(roll, 0)
        on_ = np.where(roll > 0, bl - np.cos(r0) * bl + np.sin(r0) * up, -hl + np.cos(r1) * hl + np.sin(r1) * up)
        up_ = np.where(roll > 0, np.cos(r0) * up + np.sin(r0) * bl, np.cos(r1) * up - np.sin(r1) * hl)
        gap = np.full(len(on), 1e9); i = np.arange(len(on)); w = np.flatnonzero(on)
        if len(w):
            n_ = np.searchsorted(w, i); gap = np.minimum(np.abs(i - w[np.minimum(n_, len(w) - 1)]), np.abs(i - w[np.maximum(n_ - 1, 0)])) / rate
        x = np.clip(gap / 0.10, 0, 1); x = x * x * (3 - 2 * x)               # in the air the ankle is where it was, standing the sole is
        spot = spot + ((ankle - f * on_[:, None]) - spot) * x[:, None]
        h = P[e + "UpLeg"] - spot - f * on_[:, None]
        out.append([on, spot, x, roll, yawf, up_, np.hypot(h[:, 0], h[:, 2]), P[e + "UpLeg"][:, 1] - mid[:, 1]])
    # The knee is what one sees, so it is the master (D-1977): the leg that stands says how high the hips are, the one that
    # swings says how high its foot is. From marks on the skin alone both came out a few cm wrong, and everybody squatted.
    key = os.path.basename(path).split("_")[0]
    # the marks sit behind the joint: on a nearly straight leg they say about 9 degrees more than is measured inside (people
    # walking stand at 5 to 20), on a bent one nothing
    off_ = lambda k: np.radians(9) * (1 - np.clip((k - np.radians(30)) / np.radians(40), 0, 1))
    reach = [np.linalg.norm(P[e + "UpLeg"] - P[e + "Foot"], axis=1) for e in ("Left", "Right")] if exact else [leg * np.cos(np.maximum(kn - STRAIGHT[key] - off_(kn - STRAIGHT[key]), np.radians(3)) / 2) for kn in knees(path)]
    high = [o[5] + np.sqrt(np.maximum(d * d - o[6] ** 2, 0.01)) - o[7] for o, d in zip(out, reach)]
    load = [1.0 - o[2] for o in out]; both = load[0] + load[1]
    some = both > 0.5
    if some.any():
        off = np.where(some, (high[0] * load[0] + high[1] * load[1]) / np.maximum(both, 1e-6), 0) - mid[:, 1]
        i = np.arange(len(off)); off = np.interp(i, i[some], off[some]); off = gaits.soft(off[:, None], rate, 0.10)[:, 0]
    else:
        off = np.full(len(mid), np.nan)
    hip_y = mid[:, 1] + off
    for c, o in enumerate(out):
        on, spot, x, roll, yawf, up_, h, side = o
        lift = hip_y + side - np.sqrt(np.maximum(reach[c] ** 2 - h * h, 0.01)) - up_
        lift = np.maximum(lift, 0.012 * size) * x
        rel = np.einsum("nij,nj->ni", home, (spot - root))
        out[c] = (on, rel[:, 0] / leg, rel[:, 2] / leg, lift / leg, roll, yawf - yaw)
    chest = R["Spine1"]; hips = R["Hips"]; head = R["Head"]
    rows = {}
    rows["hip"] = np.einsum("nij,nj->ni", home, mid - root) / leg
    rows["hip"][:, 1] = hip_y / (leg + up)
    rows["hips"], rows["chest"], rows["head"] = (home @ m for m in (hips, chest, head))
    for e, side in (("L", "Left"), ("R", "Right")):
        for n, a, b in (("arm", "Arm", "ForeArm"), ("fore", "ForeArm", "Hand")):
            w = np.einsum("nji,nj->ni", chest, P[side + b] - P[side + a]); rows[n + e] = w / np.linalg.norm(w, axis=1, keepdims=True)
    v = np.gradient(root, axis=0) * rate
    at = np.arange(0, (len(root) - 1) / rate, 1 / HZ); s, t = part or (0, 1e9)
    at = at[(at >= s) & (at < t)]; n = at * rate
    def take(m):
        f = m.reshape(len(m), -1).astype(float); k = np.arange(len(m))
        return np.stack([np.interp(n, k, f[:, c]) for c in range(f.shape[1])], 1)
    r = {k: take(m) for k, m in rows.items()}
    for k in ("hips", "chest", "head"):
        u, _, w = np.linalg.svd(r[k].reshape(-1, 3, 3)); r[k] = u @ w
    r["feet"] = [tuple([take(o[0][:, None].astype(float))[:, 0] > 0.5] + [take(c[:, None])[:, 0] for c in o[1:]]) for o in out]
    r["v"] = np.einsum("nij,nj->ni", take(home.reshape(-1, 9)).reshape(-1, 3, 3), take(v)) / leg
    r["yaw"] = take(yaw[:, None])[:, 0]; r["root"] = take(root) / leg
    # arms straight out is how they stand for the cameras, no movement; neither is what the cameras lost
    arms = np.minimum(r["armL"][:, 1], r["armR"][:, 1])
    bad = (r["armL"][:, 1] > -0.45) & (r["armR"][:, 1] > -0.45) | (np.abs(r["v"][:, [0, 2]]).max(1) > 9) | (r["hip"][:, 1] < 0.72)
    r["bad"] = np.zeros(len(bad), bool) if exact else np.convolve(bad, np.ones(7), "same") > 0
    return r, leg


def mirror(r):
    m = dict(r); S = np.diag([-1.0, 1, 1])
    m["hip"] = r["hip"] * [-1, 1, 1]; m["v"] = r["v"] * [-1, 1, 1]; m["root"] = r["root"] * [-1, 1, 1]; m["yaw"] = -r["yaw"]
    for k in ("hips", "chest", "head"):
        m[k] = S @ r[k] @ S
    for a, b in (("armL", "armR"), ("armR", "armL"), ("foreL", "foreR"), ("foreR", "foreL")):
        m[a] = r[b] * [-1, 1, 1]
    m["feet"] = [(f[0], -f[1], f[2], f[3], f[4], -f[5]) for f in reversed(r["feet"])]
    return m


def rot(x, y, z):
    """Lean ahead, lean to the side, turn: rad."""
    cx, sx, cz, sz = np.cos(x), np.sin(x), np.cos(z), np.sin(z)
    return turn(np.array([y]))[0] @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


def leans(m):
    return np.stack([np.arcsin(np.clip(-m[:, 1, 2], -1, 1)), np.arctan2(m[:, 0, 2], m[:, 2, 2]), np.arctan2(m[:, 1, 0], m[:, 1, 1])], 1)


# how far people lean ahead at m/s, degrees
UPRIGHT = {"chest": ([0, 1.3, 2.6, 4, 6], [1, 3.5, 8, 11, 13]), "hips": ([0, 1.3, 2.6, 4, 6], [1, 2, 5, 7, 8])}


def upright(all_):
    """The marks sit differently on everybody, and some always stoop: each person is set upright as a whole, what moves stays."""
    who = {}
    for f, r, leg in all_:
        who.setdefault(f.split("_")[0], []).append((r, leg))
    for rs in who.values():
        speed = [np.hypot(r["v"][:, 0], r["v"][:, 2]) * leg for r, leg in rs]
        good = [~r["bad"] & (r["v"][:, 2] > -0.2) for r, leg in rs]
        for k in ("chest", "hips", "head"):
            p = np.concatenate([leans(r[k][g]) for (r, _), g in zip(rs, good)])
            if k != "head":
                p[:, 0] -= np.radians(np.interp(np.concatenate([s[g] for s, g in zip(speed, good)]), *UPRIGHT[k]))
            p = p.mean(0); back = rot(*p).T
            for r, _ in rs:
                r[k] = r[k] @ back


SOFT = "143_32 143_38 143_01 143_02 143_42 104_08".split()      # goes with bent knees all the time: fine in passing, not as the walk
LOOP_S = 2.4                             # s: a stride closed to a ring and gone round this long


def rings(r, leg):
    """Steady going: the two steps whose end is most like their beginning, closed so that they go on for ever. Most recordings
    last a second; without this whoever runs straight on would change to another one all the time."""
    n = len(r["yaw"]); feet = r["feet"]
    still = ("hip", "armL", "foreL", "armR", "foreR", "v")
    x = np.concatenate([np.stack([f[1], f[2], f[3], 0.3 * f[4]], 1) * 1.5 for f in feet] + [r["hip"] * 1.5, 0.5 * r["armL"], 0.5 * r["armR"], 0.3 * r["hips"].reshape(n, -1), 0.3 * r["chest"].reshape(n, -1), 0.35 * r["v"]], 1)
    found = []
    for a in range(1, n - 15):
        for b in range(a + 15, min(a + 48, n - 1)):
            if r["bad"][a:b + 1].any() or abs(r["yaw"][b] - r["yaw"][a]) > 0.20:
                continue
            v = r["v"][a:b].mean(0); speed = np.hypot(v[0], v[2]) * leg
            if speed < 0.5 or np.abs(r["v"][a:b][:, [0, 2]] - v[[0, 2]]).max() * leg > 0.35 + 0.16 * speed:
                continue
            if any(np.abs(np.diff(f[0][a:b].astype(int))).sum() < 1 or np.abs(np.diff(np.r_[f[0][a:b], f[0][a]].astype(int))).sum() != 2 for f in feet):      # each foot once down and once up
                continue
            d = x[b] - x[a]; e = (x[b + 1] - x[b]) - (x[a + 1] - x[a])
            found.append((np.sqrt(d @ d + 4 * e @ e), a, b, v))
    found.sort(key=lambda f: f[0]); out = []; taken = []
    for err, a, b, v in found:
        if err > 0.34 or len(out) >= (1 if n < 120 else 4):
            break
        if any(np.linalg.norm(v - w) * leg < 0.35 for w in taken):
            continue
        taken.append(v); m = b - a; k = np.arange(m) / m - 0.5
        def close(c):
            f = c.reshape(len(c), -1).astype(float); g = f[a:b] - (f[b] - f[a]) * k[:, None]
            return np.tile(g, (int(np.ceil(LOOP_S * HZ / m)), 1)).reshape(-1, *c.shape[1:])
        q = {c: close(r[c]) for c in still}
        for c in ("armL", "foreL", "armR", "foreR"):
            q[c] /= np.linalg.norm(q[c], axis=1, keepdims=True)
        for c in ("hips", "chest", "head"):
            u, _, w = np.linalg.svd(close(r[c])); q[c] = u @ w
        q["feet"] = [tuple([np.tile(f[0][a:b], int(np.ceil(LOOP_S * HZ / m)))] + [close(c[:, None])[:, 0] for c in f[1:]]) for f in feet]
        for f in q["feet"]:
            f[3][:] = np.where(f[0], 0.0, np.maximum(f[3], 0))
        q["yaw"] = close(r["yaw"][:, None])[:, 0]; c, s = np.cos(q["yaw"]), np.sin(q["yaw"])
        w = np.stack([c * q["v"][:, 0] + s * q["v"][:, 2], 0 * c, -s * q["v"][:, 0] + c * q["v"][:, 2]], 1) / HZ
        q["root"] = np.concatenate([np.zeros((1, 3)), np.cumsum((w[1:] + w[:-1]) / 2, 0)]); q["bad"] = np.zeros(len(c), bool); q["round"] = m
        out.append((q, err, m / HZ, v * leg))
    return out


def ahead(r):
    """What is looked for: where the feet are and go, how fast all goes, and where it will be."""
    n = len(r["yaw"]); i = np.arange(n); c = []
    for f in r["feet"]:
        p = np.stack([f[1], f[3], f[2]], 1); w = np.gradient(p, axis=0) * HZ
        w = gaits.soft(w, HZ, 0.1)
        c += [p, w]
    c.append(r["v"][:, [0, 2]])
    w = np.gradient(r["yaw"]) * HZ
    go = np.stack([np.sin(r["yaw"]), np.cos(r["yaw"])], 1)
    for s in AHEAD:
        k = i + s * HZ; over = np.maximum(k - (n - 1), 0) / HZ; k = np.minimum(k, n - 1).astype(int)
        end = max(n - 4, 0)
        back = lambda a, y: np.stack([np.cos(-y) * a[:, 0] + np.sin(-y) * a[:, 1], -np.sin(-y) * a[:, 0] + np.cos(-y) * a[:, 1]], 1)
        vw = np.stack([np.cos(r["yaw"]) * r["v"][:, 0] + np.sin(r["yaw"]) * r["v"][:, 2], -np.sin(r["yaw"]) * r["v"][:, 0] + np.cos(r["yaw"]) * r["v"][:, 2]], 1)
        to = r["root"][k][:, [0, 2]] + vw[end] * over[:, None] - r["root"][:, [0, 2]]
        y = r["yaw"][k] + np.mean(w[end:]) * np.minimum(over, 0.3) * 0
        c.append(back(to, r["yaw"])); c.append(back(np.stack([np.sin(y), np.cos(y)], 1), r["yaw"]))
    return np.concatenate(c, 1)


def main():
    rows, looks, clips, names = [], [], [], []
    all_ = []; bent = {}
    for names_ in TAKE.values():
        for f in names_ if isinstance(names_, dict) else names_.split():
            bent.setdefault(f.split("_")[0], []).append(np.concatenate(knees(os.path.join(sys.argv[1], f + ".bvh"))))
    for who, ks in bent.items():
        STRAIGHT[who] = min(np.percentile(np.concatenate(ks), 1.5), np.radians(20)) - np.radians(4)
    for names_ in TAKE.values():
        for f, part in (names_.items() if isinstance(names_, dict) else ((x, None) for x in names_.split())):
            all_.append((f, *clip(os.path.join(sys.argv[1], f + ".bvh"), part)))
    upright(all_)
    for f, r, leg in list(all_):
        for q, err, long, v in rings(r, leg) if f not in SOFT else []:
            if "--list" in sys.argv:
                print("ring %-7s %.2f s  %+.2f aside %+.2f ahead  m/s  off by %.2f" % (f, long, v[0], v[2], err), file=sys.stderr)
            all_.append((f + "o", q, leg))
    ring = None                                                           # the rings are the last ones: from this row on
    for f, r, leg in all_:
        if f.endswith("o") and ring is None:
            ring = sum(len(x) for x in rows)
        good = ~r["bad"]; e = np.flatnonzero(np.diff(np.concatenate([[False], good, [False]]).astype(int)))
        for s, t in zip(e[0::2], e[1::2]):
            if t - s < 0.6 * HZ:
                continue
            def cut(v): return [tuple(c[s:t] for c in o) for o in v] if isinstance(v, list) else v[s:t]
            q = {k: cut(v) for k, v in r.items() if k != "round"}; whole = (t - s) - r.get("round", 0)      # a ring's last round only says what comes after it
            if "--list" in sys.argv:
                sp = np.hypot(q["v"][:, 0], q["v"][:, 2]) * leg
                print("%-7s %4.1f s  %.1f–%.1f m/s  on the ground %.2f %.2f  hips %.2f–%.2f  furthest foot %.2f" % (f, (t - s) / HZ, np.percentile(sp, 10), np.percentile(sp, 90),
                    q["feet"][0][0].mean(), q["feet"][1][0].mean(), q["hip"][:, 1].min(), q["hip"][:, 1].max(), max(np.hypot(o[1], o[2])[o[0]].max() if o[0].any() else 0 for o in q["feet"])))
            for m in (q, mirror(q)):
                clips.append((sum(len(x) for x in rows), whole))
                rows.append(row(m)[:whole]); looks.append(ahead(m)[:whole]); names.append(f)
    write("game/kv/people/moves/library.bin", rows, looks, clips, ring, len(set(names)))


def unspiked(x, near):
    """A marker that was lost throws hip, back or arm aside for one or two pictures and at once back again: nobody moves so.
    Those pictures are taken from the ones before and after (D-1995)."""
    x = x.copy()
    for k in (1, 2, 1):
        for i in range(1, len(x) - k):
            p, q = x[i - 1], x[i + k]
            mid = p + (q - p) * (np.arange(1, k + 1) / (k + 1))[:, None]
            off = np.linalg.norm(x[i:i + k] - mid, axis=1)
            if off.min() > near * 0.6 and off.max() > near and off.max() > 2.5 * np.linalg.norm(q - p):
                x[i:i + k] = mid
    return x


def row(m):
    """One movement as the numbers KvMotion reads."""
    c = [m["v"][:, [0, 2]], np.gradient(m["yaw"])[:, None] * HZ, m["hip"], quat(m["hips"]), quat(m["chest"]), quat(m["head"]), m["armL"], m["foreL"], m["armR"], m["foreR"]]
    for i, near in ((2, 0.02), (3, 0.05), (4, 0.05), (5, 0.05), (6, 0.15), (7, 0.15), (8, 0.15), (9, 0.15)):
        c[i] = unspiked(c[i], near)
    return np.concatenate(c + [np.stack([o[0].astype(float), *o[1:]], 1) for o in m["feet"]], 1)


def write(path, rows, looks, clips, ring, many):
    a = np.concatenate(rows); q = np.concatenate(looks)
    groups = [("foot", [0, 1, 2], 0.9), ("go", [3, 4, 5], 1.0), ("foot", [6, 7, 8], 0.9), ("go", [9, 10, 11], 1.0), ("v", [12, 13], 1.3)]
    for s, w in zip(range(3), (1.0, 1.2, 1.0)):
        groups += [("to", [14 + 4 * s, 15 + 4 * s], w), ("face", [16 + 4 * s, 17 + 4 * s], 0.8 * w)]
    scale = np.zeros(q.shape[1])
    for n, c, w in groups:
        far = np.sqrt(q[:, c].var(0).mean()); scale[c] = w / far if far > 1e-4 else 0.0      # always the same: nothing to look for
    q = (q * scale).astype("<f4")
    ok = np.zeros(len(a), bool)
    for s, n in clips:
        ok[s:s + n - (9 if s < ring else 0)] = True                                            # never begin where it ends at once
    at = np.flatnonzero(ok)
    # balls of like moments: most of them needn't be looked at
    rng = np.random.default_rng(3); K = min(96, len(at) // 12); mid = q[rng.choice(at, K, False)].copy()
    for _ in range(25):
        d = ((q[at, None] - mid[None]) ** 2).sum(-1); own = d.argmin(1)
        for k in range(K):
            if (own == k).any():
                mid[k] = q[at[own == k]].mean(0)
    d = np.sqrt(((q[at, None] - mid[None]) ** 2).sum(-1)); own = d.argmin(1)
    balls = []; order = []
    for k in range(K):
        m = np.flatnonzero(own == k)
        if len(m):
            m = m[np.argsort(-d[m, k])]; balls.append((len(order), len(m), d[m, k].max(), mid[k])); order += at[m].tolist()
    half = lambda m: np.pad(m, ((0, 0), (0, -m.shape[1] % 4))).astype("<f2")      # as many as fit whole pixels: Godot reads them as a picture
    A, Q = half(a), half(q)
    with open(path, "wb") as f:
        f.write(struct.pack("<8i", ring, len(a), A.shape[1], Q.shape[1], len(clips), len(balls), len(order), HZ))
        for m in (half(scale[None]).astype("<f4"), np.array(clips, "<i4"), np.array(order, "<i4"), np.array([[b[0], b[1]] for b in balls], "<i4"), np.array([b[2] for b in balls], "<f4"),
                  np.pad(np.array([b[3] for b in balls]), ((0, 0), (0, -q.shape[1] % 4))).astype("<f4"), A, Q):
            f.write(m.tobytes())
    print("%d recordings, %d moments (%.0f s, mirrored too), %d numbers each, %d to look for, %d balls, %.1f MB" % (many, len(a), len(a) / HZ, a.shape[1], q.shape[1], len(balls), os.path.getsize(path) / 1e6))


if __name__ == "__main__":
    main()
